-- NestMate backend schema (Supabase / PostgreSQL)

-- 1. User profiles, created automatically when someone signs up
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '',
  email text not null default '',
  role text not null default 'student' check (role in ('student','owner','admin')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r text := coalesce(new.raw_user_meta_data->>'role','student');
begin
  if r not in ('student','owner') then r := 'student'; end if;
  insert into public.profiles(id,name,email,role)
  values (new.id, coalesce(new.raw_user_meta_data->>'name',''), coalesce(new.email,''), r);
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- 2. Shared platform data: listings, bookings, reviews, complaints, messages, residents, settings
create table if not exists public.records (
  collection text not null,
  id text not null,
  data jsonb not null,
  updated_by uuid default auth.uid(),
  updated_at timestamptz not null default now(),
  primary key (collection, id)
);
create index if not exists records_updated_at on public.records(updated_at);

create or replace function public.touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); new.updated_by := auth.uid(); return new; end $$;
drop trigger if exists records_touch on public.records;
create trigger records_touch before insert or update on public.records
  for each row execute function public.touch();

-- 3. Audit trail of every change made through the app
create table if not exists public.audit_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  user_id uuid,
  action text not null,
  collection text not null,
  record_id text not null
);
create or replace function public.audit() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.audit_log(user_id,action,collection,record_id)
  values (auth.uid(), lower(tg_op), coalesce(new.collection,old.collection), coalesce(new.id,old.id));
  return coalesce(new,old);
end $$;
drop trigger if exists records_audit on public.records;
create trigger records_audit after insert or update or delete on public.records
  for each row execute function public.audit();

-- 4. Row-level security
alter table public.profiles enable row level security;
alter table public.records enable row level security;
alter table public.audit_log enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles for select using (id = auth.uid() or public.is_admin());
drop policy if exists "update own name" on public.profiles;
create policy "update own name" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());

-- Listings, reviews and announcements are public; bookings, complaints and messages need sign-in
drop policy if exists "read records" on public.records;
create policy "read records" on public.records for select
  using (collection in ('pgs','reviews','delp','delr','ann','set','cats','meta') or auth.role() = 'authenticated');
drop policy if exists "write records" on public.records;
create policy "write records" on public.records for insert to authenticated
  with check (collection not in ('set','ann','blk','cats','team') or public.is_admin());
drop policy if exists "update records" on public.records;
create policy "update records" on public.records for update to authenticated
  using (true) with check (collection not in ('set','ann','blk','cats','team') or public.is_admin());
drop policy if exists "delete records" on public.records;
create policy "delete records" on public.records for delete to authenticated
  using (collection not in ('set','ann','blk','cats','team') or public.is_admin());

drop policy if exists "admins read audit" on public.audit_log;
create policy "admins read audit" on public.audit_log for select using (public.is_admin());

-- 5. API access. Roles can never be changed through the API: only the name column is updatable
grant usage on schema public to anon, authenticated;
revoke all on public.profiles, public.records, public.audit_log from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (name) on public.profiles to authenticated;
grant select on public.records to anon;
grant select, insert, update, delete on public.records to authenticated;
grant select on public.audit_log to authenticated;
grant execute on function public.is_admin() to anon, authenticated;

-- 6. Sample starting data
insert into public.records(collection,id,data) values
('delp','_','[]'::jsonb),
('delr','_','[]'::jsonb),
('bookings','1','{"id":1,"pg":3,"student":"Aarav (sample)","status":"pending","hist":[{"s":"pending","ts":1798517921781}]}'::jsonb),
('cp','90001','{"id":90001,"pg":3,"student":"Aarav (sample)","cat":"Repairs and maintenance","pri":"urgent","text":"The geyser in my room has not worked for three days.","status":"in_progress","ts":1798258721779,"upd":[{"who":"owner","name":"Arjun Nair","text":"Plumber is booked for tomorrow morning.","ts":1798345121779,"st":"in_progress"}]}'::jsonb),
('cp','90002','{"id":90002,"pg":1,"student":"Riya (sample)","cat":"Food quality","pri":"normal","text":"Dinner was served cold twice this week.","status":"open","ts":1798496321779,"upd":[]}'::jsonb),
('cp','90003','{"id":90003,"pg":2,"student":"Meher (sample)","cat":"Cleanliness","pri":"normal","text":"The common bathroom is not cleaned on weekends.","status":"resolved","ts":1798085921779,"upd":[{"who":"owner","name":"Meera Rao","text":"Housekeeping now visits on Saturdays and Sundays.","ts":1798172321779,"st":"resolved"}]}'::jsonb),
('cm','1','{"id":1,"pg":1,"name":"Riya","text":"Food was good and the owner is responsive.","ts":1798345121774}'::jsonb),
('cm','2','{"id":2,"pg":3,"name":"Kabir","text":"Is the single room still available?","ts":1798586321774}'::jsonb),
('liv','Aarav (sample)','{"pg":3,"room":"12","s":"ok","ts":1793420321779}'::jsonb),
('liv','Riya (sample)','{"pg":1,"room":"204","s":"ok","ts":1790828321779}'::jsonb),
('liv','Meher (sample)','{"pg":2,"room":"7","s":"ok","ts":1788236321779}'::jsonb),
('liv','Kabir (sample)','{"pg":1,"room":"108","s":"wait","ts":1798586321779}'::jsonb),
('log','_','[]'::jsonb),
('set','_','{"appr":true,"flag":true}'::jsonb),
('meta','init','{"v":1}'::jsonb)
on conflict (collection,id) do nothing;
