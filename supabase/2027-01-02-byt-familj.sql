-- Gå med i en annan familj via länk när man redan har egna listor (2 jan 2027).
-- Kör en gång i Supabase > SQL Editor > New query > Run. Kräver 2027-01-01-dela-utanfor-familjen.sql.
-- Inget ändras i det som redan finns förrän någon väljer Gå med i appen. Går att köra igen. Ingår även sist i schema.sql.
begin;

-- Vad länken leder till: visas i frågan innan man går med.
create or replace function public.visa_familj(kod text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('hem', h.id, 'namn', h.name, 'redan', is_member(h.id),
    'med', (select coalesce(jsonb_agg(x.n order by x.j), '[]'::jsonb) from (
      select trim(m.name) as n, min(m.joined_at) as j from members m where m.household_id = h.id and trim(m.name) <> '' group by 1) x))
  from households h where h.code = kod and auth.uid() is not null;
$$;

-- Grundlistan heter 'main' i varje familj, och 'main@<familj>' när en annan familjs rad pekar på den.
create or replace function public.byt_listref(l text, fran uuid, till uuid, ny text) returns text
language sql immutable as $$
  select case when l = 'main' then coalesce(ny, 'main@' || fran) when l = 'main@' || till then 'main' else l end;
$$;

-- Byt familj. Det som ingen annan i den gamla familjen ser följer med, med samma delning som förut, så den nya familjen ser inget av det.
-- Det man delar med någon i den gamla familjen ligger kvar där. Man ser det fortfarande, och de personerna hamnar under Andra.
create or replace function public.byt_familj(kod text, fran uuid) returns table (id uuid, code text, name text)
language plpgsql security definer set search_path = public as $$
#variable_conflict use_column
declare h households; jag uuid := auth.uid(); me text := auth.uid()::text; mitt text; andra text[]; ny text;
  listor text[]; menyer text[]; grupper text[]; r docs; d jsonb;
begin
  if jag is null then raise exception 'inte inloggad'; end if;
  select * into h from households x where x.code = kod;
  if h.id is null then raise exception 'okänd kod' using errcode = 'P0002'; end if;
  if h.id = fran then return query select h.id, h.code, h.name; return; end if;
  select m.name into mitt from members m where m.household_id = fran and m.user_id = jag for update;
  if not found then raise exception 'inte medlem' using errcode = '42501'; end if;
  perform 1 from docs x where x.household_id = fran order by x.col, x.id for update;
  select coalesce(array_agg(m.user_id::text), '{}') into andra from members m where m.household_id = fran and m.user_id <> jag;

  -- bara mina, eller mina och någons utanför familjen
  select coalesce(array_agg(x.id), '{}') into listor from docs x where x.household_id = fran and x.col = 'lists' and x.data->'sh' ? me and not x.data->'sh' ?| andra;
  select coalesce(array_agg(x.id), '{}') into menyer from docs x where x.household_id = fran and x.col = 'menus' and x.data->'sh' ? me and not x.data->'sh' ?| andra;
  select coalesce(array_agg(x.id), '{}') into grupper from docs x where x.household_id = fran and x.col = 'pots' and x.data->'sh' ? me and not x.data->'sh' ?| andra;
  -- en orörd, tom grundlista lämnas kvar, annars får man två "Att handla" i onödan
  if 'main' = any(listor) and exists (select 1 from docs x where x.household_id = fran and x.col = 'lists' and x.id = 'main'
      and x.data->>'name' = 'Att handla' and jsonb_array_length(x.data->'sh') = 1)
    and not exists (select 1 from docs x where x.household_id = fran and (x.col = 'items' and coalesce(x.data->>'list', 'main') = 'main'
      or x.col = 'costs' and x.data->>'l' = 'main')) then
    listor := array_remove(listor, 'main');
  end if;
  if 'main' = any(listor) then ny := 'm' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 14); end if;

  -- de i gamla familjen som man delar något med blir kontakter, så att båda behåller det de ser
  insert into contacts (a, b)
    select p.a, p.b from (select distinct s.u from docs x cross join lateral jsonb_array_elements_text(x.data->'sh') s(u)
      where x.household_id = fran and x.col in ('lists', 'menus', 'pots') and x.data->'sh' ? me and s.u = any(andra)) q
    cross join lateral (values (jag, q.u::uuid), (q.u::uuid, jag)) p(a, b)
    on conflict do nothing;

  delete from members m where m.household_id = fran and m.user_id = jag;
  insert into members (household_id, user_id, name) values (h.id, jag, mitt) on conflict do nothing;

  -- arkiv som man har tillsammans med någon i gamla familjen: man får en egen kopia
  insert into docs (household_id, col, id, data, updated_by)
    select h.id, 'templates', 'k' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 14),
      x.data || jsonb_build_object('sh', jsonb_build_array(me)) || case when x.data ? 'l' then jsonb_build_object('l', byt_listref(x.data->>'l', fran, h.id, ny)) else '{}'::jsonb end, jag
    from docs x where x.household_id = fran and x.col = 'templates' and x.data->'sh' ? me and x.data->'sh' ?| andra;

  -- listor, tillfällen och grupper först, sedan det som ligger i dem
  for r in select * from docs x where x.household_id = fran and (
      x.col = 'lists' and x.id = any(listor) or x.col = 'menus' and x.id = any(menyer) or x.col = 'pots' and x.id = any(grupper)
      or x.col = 'templates' and x.data->'sh' ? me and not x.data->'sh' ?| andra
      or x.col = 'items' and coalesce(x.data->>'list', 'main') = any(listor)
      or x.col in ('costs', 'receipts') and x.data->>'g' = any(grupper)
      or x.col = 'dishes' and (x.data->>'m' = any(menyer) or x.data->'sh' ? me and not x.data->'sh' ?| andra
        and not exists (select 1 from docs t where t.household_id = fran and t.col = 'menus' and t.id = x.data->>'m')))
    order by array_position(array['lists', 'menus', 'pots', 'templates', 'items', 'dishes', 'costs', 'receipts'], x.col)
  loop
    d := r.data;
    if r.col = 'items' then d := d || jsonb_build_object('list', byt_listref(coalesce(d->>'list', 'main'), fran, h.id, ny));
    elsif r.col in ('menus', 'templates', 'costs') and d->>'l' is not null then d := d || jsonb_build_object('l', byt_listref(d->>'l', fran, h.id, ny));
    elsif r.col = 'dishes' and d->'sent'->>'l' is not null then d := jsonb_set(d, '{sent,l}', to_jsonb(byt_listref(d->'sent'->>'l', fran, h.id, ny)));
    end if;
    update docs x set household_id = h.id, id = case when r.col = 'lists' and r.id = 'main' then ny else r.id end, data = d, updated_at = now(), updated_by = jag
      where x.household_id = fran and x.col = r.col and x.id = r.id;
  end loop;

  -- min egen mållista för andras tillfällen och rätter, och kostnader hos andra som pekar på min grundlista
  if ny is not null then
    update docs x set data = jsonb_set(x.data, array['gl', me], to_jsonb(ny)) where x.col = 'menus' and x.data->'gl'->>me = 'main@' || fran;
    update docs x set data = jsonb_set(x.data, array['gs', me, 'l'], to_jsonb(ny)) where x.col = 'dishes' and x.data->'gs'->me->>'l' = 'main@' || fran;
    update docs x set data = x.data || jsonb_build_object('l', ny) where x.col = 'costs' and x.data->>'l' = 'main@' || fran;
  end if;
  -- länkar man redan har skickat fortsätter att gälla
  update invites i set household_id = h.id, doc_id = case when i.col = 'lists' and i.doc_id = 'main' then ny else i.doc_id end
    where i.household_id = fran and (i.col = 'lists' and i.doc_id = any(listor) or i.col = 'menus' and i.doc_id = any(menyer) or i.col = 'pots' and i.doc_id = any(grupper));
  -- väcker liveuppdateringen hos dem man delar med
  update contacts c set at = now() where c.a = jag or c.b = jag;
  return query select h.id, h.code, h.name;
end $$;

revoke all on function public.visa_familj(text), public.byt_listref(text, uuid, uuid, text), public.byt_familj(text, uuid) from public, anon;
grant execute on function public.visa_familj(text), public.byt_familj(text, uuid) to authenticated;

commit;
notify pgrst, 'reload schema';

-- Svaret som visas ska vara KLART.
select case when has_function_privilege('authenticated', 'public.byt_familj(text, uuid)', 'execute')
  and has_function_privilege('authenticated', 'public.visa_familj(text)', 'execute')
  and not has_function_privilege('anon', 'public.byt_familj(text, uuid)', 'execute')
  then 'KLART' else 'NÅGOT GICK FEL' end as svar;
