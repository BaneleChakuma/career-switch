# Database security rules

Why these rules exist: the most common real-world Supabase breach is a misconfigured database, not a hack. Typical causes are RLS left off, `using (true)` policies, Supabase's old default grants, and the secret key shipped in app code (#128). The app talks to the database directly with the publishable key, which anyone can pull out of the APK. **Only Postgres grants and RLS stand between that key and everyone's data.**

## The rules

Every migration in `supabase/migrations/` follows these. `tool/supabase_guard.dart` checks them in CI, and `supabase/tests/database/` tests them against a real Postgres.

1. **RLS in the same migration as the table.** `create table public.x` is always followed by `alter table public.x enable row level security`.
2. **One policy per operation** (select, insert, update, delete), never `for all`. Each policy says `to authenticated` and checks ownership: `using ((select auth.uid()) = user_id)`.
   - `to authenticated` alone lets any signed-in user read every row.
   - Wrap `auth.uid()` in `(select …)`, so Postgres works it out once per query, not once per row.
3. **Update policies need both `using` and `with check`**, or a user can hand their row to someone else. An update also needs a select policy, or it silently changes nothing.
4. **Never `using (true)` or `with check (true)`** on user data. **Never `disable row level security`.**
5. **No default access.** Migration `20261202122047_revoke_default_api_grants` removed Supabase's automatic grants, so a new table is reachable by nobody until its migration grants it. Grant only what the app needs, to `authenticated` only:
   `grant select, insert, update, delete on table public.x to authenticated;`
6. **Never grant to `anon`.** Signed-out people keep everything on their phone (#18, #24).
7. **No `SECURITY DEFINER` functions**: they bypass RLS and are callable through the API. Use `SECURITY INVOKER`.
8. **No `auth.role()`** (deprecated; use `to authenticated`). **No `user_metadata`** in access rules, because users can edit it. Use `app_metadata`.
9. **Views:** `create view … with (security_invoker = true)`, or they bypass RLS.
10. **Index `user_id`** on every user table: policies filter on it.

Start every user table from **`supabase/templates/user_table.sql`**. It follows all of the above, and the guard test checks it.

**Exceptions:** a migration can opt out of one rule (`using-true`, `security-definer`, `anon-grant` or `no-policy`) with a comment that gives a reason:

```sql
-- guard: allow using-true: role names are public reference data
```

Every such line needs a second look in review.

## Keys

| Key | Where it may live |
|---|---|
| Publishable key (`sb_publishable_…`) | The app (`env/*.json`, `--dart-define`) and GitHub secrets. `Env` refuses a secret key at start-up. |
| Secret key (`sb_secret_…`) or legacy `service_role` JWT | **Only** Edge Function secrets (`supabase secrets set`). Never in the app, the repo, `env/` or CI. The guard fails CI if one appears in any tracked file. |

## Testing RLS

`supabase/tests/database/guardrails.test.sql` (pgTAP) checks:
- every public table has RLS;
- nothing is granted by default;
- `anon` can use no table;
- no policy is `true`;
- on a table built like the template: user A sees only their own rows, user B can't read, change or forge them, and a signed-out client is refused.

When a real table arrives (#23 onwards), add the same user A / user B checks for it.

CI runs it in the **Database RLS tests** job. Locally, with Docker running:

```bash
npx supabase db start   # a local Postgres with every migration applied
npx supabase test db
npx supabase stop
```

## Migrations

- **Create** a migration with `npx supabase migration new <name>`. Never write the file name by hand.
- **Dev:** apply with `npx supabase db push` (linked to dev), or through the Supabase MCP while it's in write mode.
- **Prod:** apply with `npx supabase db push` linked to prod, only from `main`, after CI is green.
- **After every change**, run the Security Advisor (dashboard → Advisors, or MCP `get_advisors`) on dev and prod. It must report no errors.

## Supabase MCP for Claude

Scope it to **dev** and **read-only** by default:

```bash
claude mcp add --scope user --transport http supabase "https://mcp.supabase.com/mcp?project_ref=lcpvejhvsoxxohsjesgg&read_only=true"
```

Schema changes then go through migration files only. To apply one to dev through the MCP, add a second, write-enabled entry for that session and remove it afterwards.
