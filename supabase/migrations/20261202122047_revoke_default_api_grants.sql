-- #128 Database guardrails: nothing in `public` is reachable through the
-- Data API by default.
--
-- Supabase's old default gave every new table, function and sequence that
-- `postgres` creates in `public` to anon, authenticated and service_role,
-- so a table was public the moment it was created, even before RLS. From
-- now on, each migration grants access per table, on purpose, next to the
-- table's RLS policies (see docs/SECURITY.md and
-- supabase/templates/user_table.sql).
--
-- Follows https://supabase.com/docs/guides/api/securing-your-api
-- ("Default privileges for new tables and functions").

-- "all", not a list: Postgres 17 added MAINTAIN, and a list would miss
-- privileges added in later versions too.
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated, service_role;

alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated, service_role;

alter default privileges for role postgres in schema public
  revoke all on functions from anon, authenticated, service_role;

-- Postgres itself lets PUBLIC (every role) run new functions.
alter default privileges for role postgres in schema public
  revoke all on functions from public;
