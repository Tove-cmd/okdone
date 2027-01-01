-- Fliken Kostnader (1 jan 2027). Kör en gång i Supabase > SQL Editor > New query > Run.
-- Inget raderas eller ändras i det som redan finns. Går att köra igen. Ingår även i schema.sql.
begin;

-- pots = grupper, costs = kostnader, receipts = kvittobilder
alter table public.docs drop constraint if exists docs_col_check;
alter table public.docs add constraint docs_col_check check (col in ('items','templates','lists','foods','dishes','menus','pots','costs','receipts'));

-- En kostnad och dess kvitto följer sin grupp (fältet "g"). Finns inte gruppen ser ingen dem.
create or replace function public.pot_open(h uuid, pid text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select (data->'sh') ? auth.uid()::text from docs where household_id = h and col = 'pots' and id = pid), false);
$$;
create or replace function public.can_see(h uuid, c text, i text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select is_member(h) and case
    when c = 'lists' then jsonb_typeof(d->'sh') is distinct from 'array' or (d->'sh') ? auth.uid()::text
    when c in ('templates', 'menus', 'pots') then jsonb_typeof(d->'sh') is not distinct from 'array' and (d->'sh') ? auth.uid()::text
    when c = 'dishes' then dish_open(h, d)
    when c in ('costs', 'receipts') then pot_open(h, d->>'g')
    when c = 'items' then list_open(h, coalesce(d->>'list', 'main'))
    else true end;
$$;

-- Tas en grupp bort helt försvinner också dess kostnader och kvitton.
create or replace function public.drop_pot() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.col = 'pots' then
    delete from docs where household_id = old.household_id and col in ('costs', 'receipts') and data->>'g' = old.id;
  end if;
  return old;
end $$;
revoke all on function public.drop_pot() from public, anon;
drop trigger if exists docs_drop_pot on public.docs;
create trigger docs_drop_pot after delete on public.docs for each row execute function public.drop_pot();

-- Appen visar fliken när den här funktionen finns.
create or replace function public.kost_ok() returns integer language sql immutable as $$ select 1 $$;
grant execute on function public.pot_open(uuid, text), public.kost_ok() to authenticated;

commit;
notify pgrst, 'reload schema';

-- Svaret som visas ska vara KLART.
select case when exists (select 1 from pg_trigger where tgname = 'docs_drop_pot')
  and exists (select 1 from pg_constraint where conname = 'docs_col_check' and pg_get_constraintdef(oid) like '%receipts%')
  and public.kost_ok() = 1
  then 'KLART' else 'NÅGOT GICK FEL' end as svar;
