-- #23 One row per person: their finished quiz, matches and chosen role,
-- so they come back after a reinstall or on another phone.
--
-- The app saves here only after the person agrees ("Save your results?",
-- #18); `consent` keeps what they agreed to and when.

create table public.user_results (
  -- The primary key is also the index the policies need. Deleting the
  -- account deletes the row (#131).
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  -- The finished quiz, as quiz_draft.dart writes it: content version,
  -- options picked, and anything typed under "Something else".
  answers jsonb,
  -- Role ids of the best matches, best first.
  top_roles text[] not null default '{}',
  -- The role picked with "Start this plan".
  chosen_role text,
  consent jsonb,
  updated_at timestamptz not null default now(),

  -- The app writes here directly, so cap what one account can store.
  constraint user_results_answers_size
    check (octet_length(answers::text) <= 32768),
  constraint user_results_consent_size
    check (octet_length(consent::text) <= 1024),
  constraint user_results_top_roles_size
    check (octet_length(array_to_string(top_roles, ',')) <= 1024),
  constraint user_results_chosen_role_size
    check (char_length(chosen_role) <= 64)
);

alter table public.user_results enable row level security;

create policy "Users read their own results"
  on public.user_results for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users add their own results"
  on public.user_results for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users change their own results"
  on public.user_results for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- No delete: the app replaces the row, and deleting the account removes it.
grant select, insert, update on table public.user_results to authenticated;

-- Keeps updated_at honest whatever the app sends.
create function public.user_results_touch()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger user_results_touch
  before insert or update on public.user_results
  for each row execute function public.user_results_touch();
