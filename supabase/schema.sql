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

-- vilka samlingar som finns (dishes = menyns rätter, pots/costs/receipts = Kostnader)
alter table public.docs drop constraint if exists docs_col_check;
alter table public.docs add constraint docs_col_check check (col in ('items','templates','lists','foods','dishes','menus','pots','costs','receipts'));

create or replace function public.is_member(h uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members where household_id = h and user_id = auth.uid());
$$;

-- Vem ser vad: en lista med fältet "sh" (lista med användar-id) syns bara för dem.
-- Saknas "sh" fylls det i med dem som är med just då (stamp_sh nedan), så den som går med senare ser inget
-- förrän någon delar. Samma sak gäller Arkiv (templates) och tillfällen (menus). Varor följer sin lista (fältet "list", annars "main").
create or replace function public.list_open(h uuid, lid text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select jsonb_typeof(data->'sh') is distinct from 'array' or (data->'sh') ? auth.uid()::text
    from docs where household_id = h and col = 'lists' and id = lid), true);
$$;
-- En rätt följer sitt tillfälle (fältet "m"). Finns inte tillfället gäller rättens eget "sh".
create or replace function public.dish_open(h uuid, d jsonb) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(
    (select (data->'sh') ? auth.uid()::text from docs where household_id = h and col = 'menus' and id = d->>'m'),
    (d->'sh') ? auth.uid()::text, false);
$$;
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
-- Det som redan finns: alla som är med i dag behåller det de ser.
insert into public.docs (household_id, col, id, data)
  select distinct household_id, 'lists', 'main', '{"name":"Att handla","at":0,"type":"mat"}'::jsonb
  from public.docs where col = 'items' and coalesce(data->>'list', 'main') = 'main'
  on conflict do nothing;
update public.docs set data = data
  where col in ('lists', 'templates', 'menus', 'dishes') and jsonb_typeof(data->'sh') is distinct from 'array';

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
grant execute on function public.dish_open(uuid, jsonb) to authenticated;
grant execute on function public.can_see(uuid, text, text, jsonb) to authenticated;
revoke all on public.households, public.members, public.docs from anon;

-- Liveuppdateringar
do $$ begin
  begin alter publication supabase_realtime add table public.docs; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.members; exception when duplicate_object then null; end;
end $$;

-- ---------- Dela med personer utanför familjen ----------
-- Samma som 2027-01-01-dela-utanfor-familjen.sql. Ersätter can_see och reglerna för docs ovan.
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


-- ---------- Byt familj ----------
-- Samma som 2027-01-02-byt-familj.sql.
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
