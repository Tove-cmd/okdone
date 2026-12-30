-- Nya medlemmar ser ingen Meny förrän någon delar ett tillfälle (30 dec 2026).
-- Kör en gång i Supabase > SQL Editor > New query > Run. Inget raderas. Går att köra igen. Ingår även i schema.sql.
begin;

-- En rätt följer sitt tillfälle (fältet "m"). Finns inte tillfället gäller rättens eget "sh".
create or replace function public.dish_open(h uuid, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(
    (select (data->'sh') ? auth.uid()::text from docs where household_id = h and col = 'menus' and id = d->>'m'),
    (d->'sh') ? auth.uid()::text, false);
$$;
create or replace function public.can_see(h uuid, c text, i text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select is_member(h) and case
    when c = 'lists' then jsonb_typeof(d->'sh') is distinct from 'array' or (d->'sh') ? auth.uid()::text
    when c in ('templates', 'menus') then jsonb_typeof(d->'sh') is not distinct from 'array' and (d->'sh') ? auth.uid()::text
    when c = 'dishes' then dish_open(h, d)
    when c = 'items' then list_open(h, coalesce(d->>'list', 'main'))
    else true end;
$$;

-- En lista, ett arkiv eller ett tillfälle utan "sh" delas med dem som är med i hushållet just nu, aldrig med dem som går med senare.
create or replace function public.stamp_sh() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (new.col in ('lists', 'templates', 'menus')
      or new.col = 'dishes' and not exists (select 1 from docs t where t.household_id = new.household_id and t.col = 'menus' and t.id = new.data->>'m'))
    and jsonb_typeof(new.data->'sh') is distinct from 'array' then
    new.data := new.data || jsonb_build_object('sh', coalesce(
      (select jsonb_agg(m.user_id::text order by m.joined_at) from members m where m.household_id = new.household_id), '[]'::jsonb));
  end if;
  -- grundlistan "Att handla" ska alltid ha en egen rad, annars syns den för alla
  if new.col = 'items' and coalesce(new.data->>'list', 'main') = 'main' then
    insert into docs (household_id, col, id, data)
      values (new.household_id, 'lists', 'main', '{"name":"Att handla","at":0,"type":"mat"}'::jsonb)
      on conflict do nothing;
  end if;
  return new;
end $$;
revoke all on function public.stamp_sh() from public, anon;
drop trigger if exists docs_stamp_sh on public.docs;
create trigger docs_stamp_sh before insert or update on public.docs for each row execute function public.stamp_sh();
-- Tas ett tillfälle bort behåller rätterna samma delning tills de också är borta.
create or replace function public.keep_dish_sh() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.col = 'menus' then
    update docs set data = data || jsonb_build_object('sh', coalesce(old.data->'sh', '[]'::jsonb))
      where household_id = old.household_id and col = 'dishes' and data->>'m' = old.id;
  end if;
  return old;
end $$;
revoke all on function public.keep_dish_sh() from public, anon;
drop trigger if exists docs_keep_dish_sh on public.docs;
create trigger docs_keep_dish_sh after delete on public.docs for each row execute function public.keep_dish_sh();
-- Det som redan finns: alla som är med i dag behåller det de ser.
insert into public.docs (household_id, col, id, data)
  select distinct household_id, 'lists', 'main', '{"name":"Att handla","at":0,"type":"mat"}'::jsonb
  from public.docs where col = 'items' and coalesce(data->>'list', 'main') = 'main'
  on conflict do nothing;
update public.docs set data = data
  where col in ('lists', 'templates', 'menus', 'dishes') and jsonb_typeof(data->'sh') is distinct from 'array';

grant execute on function public.dish_open(uuid, jsonb) to authenticated;

commit;

-- Svaret som visas ska vara KLART.
select case when exists (select 1 from pg_trigger where tgname = 'docs_keep_dish_sh')
  and not exists (select 1 from public.docs where col in ('lists', 'templates', 'menus') and jsonb_typeof(data->'sh') is distinct from 'array')
  then 'KLART' else 'NÅGOT GICK FEL' end as svar;
