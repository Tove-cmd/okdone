-- Dela listor, kostnadsgrupper och tillfällen i Meny med personer utanför familjen (2 jan 2027).
-- Kör en gång i Supabase > SQL Editor > New query > Run.
-- Inget raderas eller ändras i det som redan finns. Går att köra igen. Ingår även sist i schema.sql.
begin;

-- Personer man kan dela med utanför familjen. Två rader per par, en åt varje håll.
create table if not exists public.contacts (
  a uuid not null references auth.users on delete cascade,
  b uuid not null references auth.users on delete cascade,
  at timestamptz not null default now(),
  primary key (a, b)
);
-- En inbjudan gäller en person och en lista, en kostnadsgrupp eller ett tillfälle i Meny (who = personen i gruppen som ska kopplas, om någon).
create table if not exists public.invites (
  code text primary key,
  household_id uuid not null,
  col text not null,
  doc_id text not null,
  who text,
  inviter uuid not null references auth.users on delete cascade,
  at timestamptz not null default now(),
  used_by uuid references auth.users on delete cascade
);
alter table public.invites drop constraint if exists invites_col_check;
alter table public.invites add constraint invites_col_check check (col in ('lists', 'pots', 'menus'));
alter table public.contacts enable row level security;
alter table public.invites enable row level security; -- inga regler: nås bara via funktionerna nedan
drop policy if exists "contacts read" on public.contacts;
create policy "contacts read" on public.contacts for select to authenticated using (a = auth.uid());
revoke all on public.contacts, public.invites from public, anon, authenticated;
grant select on public.contacts to authenticated;

-- Gäst: inte med i familjen, men känner någon där.
create or replace function public.is_guest(h uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select not is_member(h) and exists (
    select 1 from contacts c join members m on m.user_id = c.b where c.a = auth.uid() and m.household_id = h);
$$;
-- En gäst ser bara listor, grupper och tillfällen där gästens id står i "sh", och det som ligger i dem. Allt annat är stängt.
create or replace function public.guest_sees(h uuid, c text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select is_guest(h) and coalesce(case
    when c in ('lists', 'pots', 'menus') then jsonb_typeof(d->'sh') = 'array' and (d->'sh') ? auth.uid()::text
    when c = 'items' then (select jsonb_typeof(l.data->'sh') = 'array' and (l.data->'sh') ? auth.uid()::text
      from docs l where l.household_id = h and l.col = 'lists' and l.id = coalesce(d->>'list', 'main'))
    when c = 'dishes' then (select jsonb_typeof(t.data->'sh') = 'array' and (t.data->'sh') ? auth.uid()::text
      from docs t where t.household_id = h and t.col = 'menus' and t.id = d->>'m')
    when c in ('costs', 'receipts') then pot_open(h, d->>'g')
    else false end, false);
$$;
-- Familjens regler är samma som förut, med gästerna som tillägg.
create or replace function public.can_see(h uuid, c text, i text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select case when is_member(h) then case
    when c = 'lists' then jsonb_typeof(d->'sh') is distinct from 'array' or (d->'sh') ? auth.uid()::text
    when c in ('templates', 'menus', 'pots') then jsonb_typeof(d->'sh') is not distinct from 'array' and (d->'sh') ? auth.uid()::text
    when c = 'dishes' then dish_open(h, d)
    when c in ('costs', 'receipts') then pot_open(h, d->>'g')
    when c = 'items' then list_open(h, coalesce(d->>'list', 'main'))
    else true end
  else guest_sees(h, c, d) end;
$$;

-- Gäster får ändra listan och lägga till, ändra och ta bort det som ligger i den, men inte skapa eller ta bort själva listan.
drop policy if exists "docs insert" on public.docs;
create policy "docs insert" on public.docs for insert to authenticated
  with check (is_member(household_id) or (col in ('items', 'dishes', 'costs', 'receipts') and guest_sees(household_id, col, data)));
drop policy if exists "docs update" on public.docs;
create policy "docs update" on public.docs for update to authenticated
  using (can_see(household_id, col, id, data)) with check (is_member(household_id) or guest_sees(household_id, col, data));
drop policy if exists "docs delete" on public.docs;
create policy "docs delete" on public.docs for delete to authenticated
  using (can_see(household_id, col, id, data) and (is_member(household_id) or col in ('items', 'dishes', 'costs', 'receipts')));

-- Bara familjen som har listan väljer vem som ser den, och ingen kan flytta en rad till en annan familj.
-- Körs med användarens egna rättigheter (inte security definer), så att funktionerna nedan får ändra "sh".
create or replace function public.guard_docs() returns trigger
language plpgsql set search_path = public as $$
begin
  if current_user = 'authenticated' then
    if new.household_id <> old.household_id or new.col <> old.col or new.id <> old.id then
      raise exception 'raden kan inte flyttas' using errcode = '42501';
    end if;
    if new.col in ('lists', 'pots', 'menus') and not is_member(old.household_id) then
      new.data := new.data || jsonb_build_object('sh', old.data->'sh');
    end if;
  end if;
  return new;
end $$;
drop trigger if exists docs_guard on public.docs;
create trigger docs_guard before update on public.docs for each row execute function public.guard_docs();

-- Personer utanför familjen: dels dem man själv kan dela med (mine, med deras familjers id),
-- dels namnet på dem som någon annan i familjen har delat en lista med som man själv ser.
create or replace function public.personer() returns table (id uuid, name text, mine boolean, hhs uuid[])
language sql stable security definer set search_path = public as $$
  with my as (select household_id from members where user_id = auth.uid()),
  ut as (
    select c.b as u, true as mine from contacts c where c.a = auth.uid()
    union all
    select m.user_id, false from docs d
      cross join lateral jsonb_array_elements_text(case when jsonb_typeof(d.data->'sh') = 'array' then d.data->'sh' else '[]'::jsonb end) s
      join members m on m.user_id::text = s
      where d.household_id in (select household_id from my) and d.col in ('lists', 'pots', 'menus') and (d.data->'sh') ? auth.uid()::text
        and exists (select 1 from contacts c join members f on f.user_id = c.a where c.b = m.user_id and f.household_id = d.household_id)
  )
  select ut.u, (select m.name from members m where m.user_id = ut.u order by m.joined_at desc limit 1), bool_or(ut.mine),
    case when bool_or(ut.mine) then (select array_agg(m.household_id) from members m where m.user_id = ut.u) end
  from ut
  where ut.u <> auth.uid() and not exists (select 1 from members m where m.user_id = ut.u and m.household_id in (select household_id from my))
  group by ut.u;
$$;

create or replace function public.skapa_inbjudan(hem uuid, sort text, dok text, person text default null) returns text
language plpgsql security definer set search_path = public as $$
declare k text;
begin
  if not is_member(hem) or sort not in ('lists', 'pots', 'menus') or not exists (
    select 1 from docs d where d.household_id = hem and d.col = sort and d.id = dok and can_see(hem, d.col, d.id, d.data)) then
    raise exception 'finns inte' using errcode = 'P0002';
  end if;
  k := substr(replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''), 1, 24);
  insert into invites (code, household_id, col, doc_id, who, inviter) values (k, hem, sort, dok, nullif(person, ''), auth.uid());
  return k;
end $$;

-- Vem bjuder in, och till vad? Visas på välkomstsidan.
create or replace function public.visa_inbjudan(kod text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'av', (select m.name from members m where m.user_id = i.inviter and m.household_id = i.household_id),
    'namn', coalesce(d.data->>'name', d.data->>'n'))
  from invites i join docs d on d.household_id = i.household_id and d.col = i.col and d.id = i.doc_id
  where i.code = kod and auth.uid() is not null and i.at > now() - interval '14 days' and (i.used_by is null or i.used_by = auth.uid());
$$;

-- Svar: {lage: 'ny' | 'redan' | 'egen' | 'slut', hem, sort, dok, av, namn}
create or replace function public.ta_emot_inbjudan(kod text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare i invites; d docs; me text := auth.uid()::text; mitt text; av text; w jsonb; pid text; r jsonb;
begin
  if auth.uid() is null then raise exception 'inte inloggad'; end if;
  select * into i from invites where code = kod for update;
  if i.code is null then return '{"lage":"slut"}'; end if;
  select * into d from docs where household_id = i.household_id and col = i.col and id = i.doc_id for update;
  select name into av from members where user_id = i.inviter and household_id = i.household_id;
  r := jsonb_build_object('hem', i.household_id, 'sort', i.col, 'dok', i.doc_id, 'av', av, 'namn', coalesce(d.data->>'name', d.data->>'n'));
  if i.inviter = auth.uid() then return r || '{"lage":"egen"}'; end if;
  -- samma person öppnar länken igen: inget läggs till, så att den som tagits bort inte kommer tillbaka
  if i.used_by = auth.uid() then return r || '{"lage":"redan"}'; end if;
  -- länken slutar gälla efter 14 dagar, när någon använt den och när den som bjöd in inte längre ser listan
  if i.used_by is not null or i.at < now() - interval '14 days' or d.id is null or av is null
    or not coalesce(jsonb_typeof(d.data->'sh') = 'array' and (d.data->'sh') ? i.inviter::text, false) then
    return '{"lage":"slut"}';
  end if;
  if not is_member(i.household_id) then
    update invites set used_by = auth.uid() where code = kod;
    insert into contacts (a, b) values (i.inviter, auth.uid()), (auth.uid(), i.inviter) on conflict do nothing;
  end if;
  select name into mitt from members where user_id = auth.uid() order by joined_at desc limit 1;
  mitt := coalesce(nullif(trim(mitt), ''), 'Gäst');
  if not (d.data->'sh') ? me then d.data := jsonb_set(d.data, '{sh}', (d.data->'sh') || to_jsonb(me)); end if;
  if i.col = 'lists' then
    d.data := d.data || jsonb_build_object('log', coalesce(d.data->'log', '[]'::jsonb) || jsonb_build_array(jsonb_build_object(
      'i', 'b' || substr(kod, 1, 10), 't', floor(extract(epoch from now()) * 1000)::bigint, 'u', i.inviter, 'n', av, 'a', 'dela',
      'p', jsonb_build_array(me), 'm', '[]'::jsonb)));
  elsif i.col = 'pots' then
    -- i en kostnadsgrupp kopplas kontot till rätt person: den som valts, annars samma namn, annars en ny
    w := case when jsonb_typeof(d.data->'w') = 'array' then d.data->'w' else '[]'::jsonb end;
    if not exists (select 1 from jsonb_array_elements(w) x where x->>'u' = me) then
      select x->>'id' into pid from jsonb_array_elements(w) x
        where coalesce(x->>'u', '') = '' and (x->>'id' = i.who or i.who is null and lower(trim(x->>'n')) = lower(trim(mitt))) limit 1;
      if pid is null then
        w := w || jsonb_build_array(jsonb_build_object('id', 'b' || substr(kod, 1, 10), 'n', mitt, 'k', 1, 'u', me));
      else
        select jsonb_agg(case when x->>'id' = pid then x || jsonb_build_object('u', me) else x end order by nr) into w
          from jsonb_array_elements(w) with ordinality e(x, nr);
      end if;
    end if;
    d.data := d.data || jsonb_build_object('w', w, 'dela', true);
  end if;
  update docs set data = d.data, updated_at = now(), updated_by = auth.uid()
    where household_id = d.household_id and col = d.col and id = d.id;
  return r || '{"lage":"ny"}';
end $$;

-- Sluta dela med en person helt, åt båda hållen. Listorna ligger kvar hos den familj som har dem.
create or replace function public.ta_bort_person(vem uuid) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if not exists (select 1 from contacts where a = me and b = vem) then return; end if;
  delete from contacts where (a = me and b = vem) or (a = vem and b = me);
  update docs d set data = d.data || jsonb_build_object('sh', (d.data->'sh') - x.ut::text)
      || case when d.col = 'pots' and jsonb_typeof(d.data->'w') = 'array' then jsonb_build_object('w', (
        select coalesce(jsonb_agg(case when p->>'u' = x.ut::text then p || '{"u":""}' else p end order by nr), '[]'::jsonb)
        from jsonb_array_elements(d.data->'w') with ordinality e(p, nr))) else '{}'::jsonb end
    from (select m.household_id, vem as ut from members m where m.user_id = me
          union select m.household_id, me from members m where m.user_id = vem) x
    where d.household_id = x.household_id and d.col in ('lists', 'pots', 'menus') and jsonb_typeof(d.data->'sh') = 'array'
      and (d.data->'sh') ? me::text and (d.data->'sh') ? vem::text
      and not exists (select 1 from members m where m.household_id = d.household_id and m.user_id = x.ut);
end $$;

-- En gäst tar bort ett tillfälle för egen del. Familjen som har det behåller det.
create or replace function public.lamna_delning(hem uuid, sort text, dok text) returns void
language sql security definer set search_path = public as $$
  update docs set data = data || jsonb_build_object('sh', (data->'sh') - auth.uid()::text)
    where household_id = hem and col = sort and id = dok and col in ('lists', 'menus') and guest_sees(hem, col, data);
$$;

-- Familjens namn: alla i familjen kan läsa och ändra det (sidan Personer).
create or replace function public.familjenamn(hem uuid, nytt text default null) returns text
language plpgsql security definer set search_path = public as $$
declare n text;
begin
  if auth.uid() is null or not is_member(hem) then raise exception 'inte medlem'; end if;
  if nullif(trim(nytt), '') is not null then update households set name = left(trim(nytt), 40) where id = hem; end if;
  select name into n from households where id = hem;
  return n;
end $$;
revoke all on function public.familjenamn(uuid, text) from public, anon;
grant execute on function public.familjenamn(uuid, text) to authenticated;

revoke all on function public.lamna_delning(uuid, text, text), public.personer(), public.skapa_inbjudan(uuid, text, text, text), public.visa_inbjudan(text),
  public.ta_emot_inbjudan(text), public.ta_bort_person(uuid) from public, anon;
grant execute on function public.is_guest(uuid), public.guest_sees(uuid, text, jsonb), public.lamna_delning(uuid, text, text), public.personer(),
  public.skapa_inbjudan(uuid, text, text, text), public.visa_inbjudan(text), public.ta_emot_inbjudan(text),
  public.ta_bort_person(uuid) to authenticated;
do $$ begin
  begin alter publication supabase_realtime add table public.contacts; exception when duplicate_object then null; end;
end $$;

commit;
notify pgrst, 'reload schema';

-- Svaret som visas ska vara KLART.
select case when exists (select 1 from pg_trigger where tgname = 'docs_guard')
  and exists (select 1 from pg_policies where tablename = 'docs' and policyname = 'docs insert' and with_check like '%guest_sees%')
  and has_function_privilege('authenticated', 'public.ta_emot_inbjudan(text)', 'execute')
  and not has_table_privilege('authenticated', 'public.invites', 'select')
  and has_function_privilege('authenticated', 'public.lamna_delning(uuid, text, text)', 'execute')
  then 'KLART' else 'NÅGOT GICK FEL' end as svar;
