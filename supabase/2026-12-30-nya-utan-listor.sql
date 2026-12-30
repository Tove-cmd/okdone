-- Nya medlemmar börjar utan delade listor (30 dec 2026). Kör en gång i Supabase > SQL Editor > New query > Run.
-- Inget raderas. Går att köra igen. Ingår även i schema.sql.
begin;

create or replace function public.can_see(h uuid, c text, i text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select is_member(h) and case
    when c = 'lists' then jsonb_typeof(d->'sh') is distinct from 'array' or (d->'sh') ? auth.uid()::text
    when c = 'templates' then jsonb_typeof(d->'sh') is not distinct from 'array' and (d->'sh') ? auth.uid()::text
    when c = 'items' then list_open(h, coalesce(d->>'list', 'main'))
    else true end;
$$;

-- En lista eller ett arkiv utan "sh" delas med dem som är med i hushållet just nu, aldrig med dem som går med senare.
create or replace function public.stamp_sh() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.col in ('lists', 'templates') and jsonb_typeof(new.data->'sh') is distinct from 'array' then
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
-- Det som redan finns: alla som är med i dag behåller det de ser.
insert into public.docs (household_id, col, id, data)
  select distinct household_id, 'lists', 'main', '{"name":"Att handla","at":0,"type":"mat"}'::jsonb
  from public.docs where col = 'items' and coalesce(data->>'list', 'main') = 'main'
  on conflict do nothing;
update public.docs set data = data
  where col in ('lists', 'templates') and jsonb_typeof(data->'sh') is distinct from 'array';

commit;
