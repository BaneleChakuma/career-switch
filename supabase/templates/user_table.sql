-- Template for a table that holds one user's data (#128).
-- Copy into a new migration (`npx supabase migration new <name>`), rename
-- `things`, and keep every part. docs/SECURITY.md explains each rule.
-- This folder is not a migration folder, so this file is never applied.

create table public.things (
  id uuid primary key default gen_random_uuid(),
  -- Whose row this is. Deleting the account deletes the row (#131).
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
  -- your columns here
);

-- RLS in the same migration as the table, always.
alter table public.things enable row level security;

-- Policies use (select auth.uid()) so Postgres works it out once per
-- query, not once per row.
create index things_user_id_idx on public.things (user_id);

-- One policy per operation, each for signed-in users only, each checking
-- ownership. "to authenticated" alone would let any user read every row.
create policy "Users read their own things"
  on public.things for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users add their own things"
  on public.things for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

-- UPDATE needs both: "using" picks the rows, "with check" stops a row
-- being handed to someone else.
create policy "Users change their own things"
  on public.things for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete their own things"
  on public.things for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- New tables get no access by default (migration
-- 20261202122047_revoke_default_api_grants). Grant only what the app
-- needs, to signed-in users only. Never to anon.
grant select, insert, update, delete on table public.things to authenticated;
