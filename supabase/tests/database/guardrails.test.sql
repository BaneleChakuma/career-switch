-- #128 Database guardrails, checked against a real Postgres with the
-- project's migrations applied. Run: npx supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

-- Rules for the whole public schema.

select is(
  (select count(*)::int from pg_tables
    where schemaname = 'public' and not rowsecurity),
  0,
  'every table in public has row level security on'
);

-- Shows the offending default ACLs, if any, so a failure says why.
select is(
  (select string_agg(d.defaclobjtype::text || ' ' || d.defaclacl::text, '; ')
    from pg_default_acl d
    join pg_namespace n on n.oid = d.defaclnamespace
    where n.nspname = 'public'
      and d.defaclrole = 'postgres'::regrole
      and d.defaclacl::text ~ '(anon|authenticated|service_role)=|[{,]=X'),
  null,
  'new tables, functions and sequences in public are granted to nobody by default'
);

select is(
  (select count(*)::int from information_schema.role_table_grants
    where table_schema = 'public' and grantee = 'anon'),
  0,
  'signed-out users (anon) can use no table in public'
);

select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public' and (qual = 'true' or with_check = 'true')),
  0,
  'no policy lets everyone in'
);

-- The user-table pattern (supabase/templates/user_table.sql), tried with
-- two users. Built inside this transaction and rolled back afterwards.

create table public.guard_things (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  note text
);
alter table public.guard_things enable row level security;
create policy "read own" on public.guard_things for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "add own" on public.guard_things for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "change own" on public.guard_things for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
grant select, insert, update, delete on table public.guard_things to authenticated;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.test'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.test');

-- User A saves a row.
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
insert into public.guard_things (note) values ('A''s note');
select is(
  (select count(*)::int from public.guard_things),
  1,
  'user A sees their own row'
);

-- User B can't see it, change it, or save a row as A.
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
select is(
  (select count(*)::int from public.guard_things),
  0,
  'user B cannot read user A''s row'
);
update public.guard_things set note = 'changed by B';
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
select is(
  (select note from public.guard_things),
  'A''s note',
  'user B cannot change user A''s row'
);
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
select throws_ok(
  $$insert into public.guard_things (user_id, note)
    values ('00000000-0000-0000-0000-00000000000a', 'pretending to be A')$$,
  '42501',
  null,
  'user B cannot save a row as user A'
);

-- Signed out: no access to the table at all.
reset role;
set local role anon;
select throws_ok(
  'select * from public.guard_things',
  '42501',
  null,
  'a signed-out client cannot read the table'
);

reset role;
select * from finish();
rollback;
