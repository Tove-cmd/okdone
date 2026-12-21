-- OK, done: databas för delade listor.
-- Klistra in allt i Supabase > SQL Editor > New query och tryck Run. Går att köra flera gånger.

create extension if not exists pgcrypto;

-- Ett hushåll = en familj som delar listor. Koden finns i inbjudningslänken.
create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null default 'Familjen',
  created_by uuid references auth.users on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.members (
  household_id uuid not null references public.households on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  name text not null default '',
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

-- All appdata (varor, listor, mallar, egna varor) som JSON, en rad per dokument.
create table if not exists public.docs (
  household_id uuid not null references public.households on delete cascade,
  col text not null,
  id text not null,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid(),
  primary key (household_id, col, id)
);

-- vilka samlingar som finns (dishes = menyns rätter)
alter table public.docs drop constraint if exists docs_col_check;
alter table public.docs add constraint docs_col_check check (col in ('items','templates','lists','foods','dishes','menus'));

create or replace function public.is_member(h uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members where household_id = h and user_id = auth.uid());
$$;

-- Vem ser vad: en lista med fältet "sh" (lista med användar-id) syns bara för dem.
-- Utan "sh" syns listan för alla i hushållet. Varor följer sin lista (fältet "list", annars "main").
create or replace function public.list_open(h uuid, lid text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select jsonb_typeof(data->'sh') is distinct from 'array' or (data->'sh') ? auth.uid()::text
    from docs where household_id = h and col = 'lists' and id = lid), true);
$$;
create or replace function public.can_see(h uuid, c text, i text, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select is_member(h) and case
    when c = 'lists' then jsonb_typeof(d->'sh') is distinct from 'array' or (d->'sh') ? auth.uid()::text
    when c = 'items' then list_open(h, coalesce(d->>'list', 'main'))
    else true end;
$$;

alter table public.households enable row level security;
alter table public.members enable row level security;
alter table public.docs enable row level security;

drop policy if exists "hh read" on public.households;
create policy "hh read" on public.households for select to authenticated using (is_member(id));

drop policy if exists "members read" on public.members;
create policy "members read" on public.members for select to authenticated using (is_member(household_id));
drop policy if exists "members rename self" on public.members;
create policy "members rename self" on public.members for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "members leave self" on public.members;
create policy "members leave self" on public.members for delete to authenticated
  using (user_id = auth.uid());

drop policy if exists "docs read" on public.docs;
create policy "docs read" on public.docs for select to authenticated using (can_see(household_id, col, id, data));
drop policy if exists "docs insert" on public.docs;
create policy "docs insert" on public.docs for insert to authenticated with check (is_member(household_id));
drop policy if exists "docs update" on public.docs;
create policy "docs update" on public.docs for update to authenticated using (can_see(household_id, col, id, data)) with check (is_member(household_id));
drop policy if exists "docs delete" on public.docs;
create policy "docs delete" on public.docs for delete to authenticated using (can_see(household_id, col, id, data));

-- Skapa ett nytt hushåll och bli medlem.
create or replace function public.create_household(hh_name text, member_name text)
returns table (id uuid, code text, name text)
language plpgsql security definer set search_path = public as $$
declare h households;
begin
  if auth.uid() is null then raise exception 'inte inloggad'; end if;
  insert into households (code, name, created_by)
    values (substr(replace(gen_random_uuid()::text, '-', ''), 1, 12), coalesce(nullif(trim(hh_name), ''), 'Familjen'), auth.uid())
    returning * into h;
  insert into members (household_id, user_id, name) values (h.id, auth.uid(), left(coalesce(member_name, ''), 40));
  return query select h.id, h.code, h.name;
end $$;

-- Gå med via koden i en inbjudningslänk.
create or replace function public.join_household(hh_code text, member_name text)
returns table (id uuid, code text, name text)
language plpgsql security definer set search_path = public as $$
declare h households;
begin
  if auth.uid() is null then raise exception 'inte inloggad'; end if;
  select * into h from households where households.code = hh_code;
  if h.id is null then raise exception 'okänd kod'; end if;
  insert into members (household_id, user_id, name) values (h.id, auth.uid(), left(coalesce(member_name, ''), 40))
    on conflict (household_id, user_id) do update set name = excluded.name;
  return query select h.id, h.code, h.name;
end $$;

revoke all on function public.create_household(text, text) from public, anon;
revoke all on function public.join_household(text, text) from public, anon;
grant execute on function public.create_household(text, text) to authenticated;
grant execute on function public.join_household(text, text) to authenticated;

-- Tabellrättigheter (Supabase ger inte längre detta automatiskt).
-- Inloggade (även anonyma) användare får läsa/skriva; RLS ovan avgör vilka rader.
grant usage on schema public to authenticated;
grant select on public.households to authenticated;
grant select, update, delete on public.members to authenticated;
grant select, insert, update, delete on public.docs to authenticated;
grant execute on function public.is_member(uuid) to authenticated;
grant execute on function public.list_open(uuid, text) to authenticated;
grant execute on function public.can_see(uuid, text, text, jsonb) to authenticated;
revoke all on public.households, public.members, public.docs from anon;

-- Liveuppdateringar
do $$ begin
  begin alter publication supabase_realtime add table public.docs; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.members; exception when duplicate_object then null; end;
end $$;
