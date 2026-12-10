-- #23 user_results: people see and change only their own row.
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.test'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.test');

-- User A saves, then saves again (the app's upsert).
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
insert into public.user_results (user_id, chosen_role)
  values ('00000000-0000-0000-0000-00000000000a', 'qa');
insert into public.user_results (user_id, chosen_role)
  values ('00000000-0000-0000-0000-00000000000a', 'data')
  on conflict (user_id) do update set chosen_role = excluded.chosen_role;
select is(
  (select string_agg(chosen_role, ',') from public.user_results),
  'data',
  'user A saves twice and has one row, the latest'
);
select throws_ok(
  $$update public.user_results set chosen_role = repeat('x', 65)$$,
  '23514', null, 'an oversized value is refused'
);
select throws_ok(
  $$update public.user_results
    set user_id = '00000000-0000-0000-0000-00000000000b'$$,
  '42501', null, 'user A cannot hand their row to user B'
);

-- User B.
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}', true);
select is(
  (select count(*)::int from public.user_results), 0,
  'user B cannot read user A''s row'
);
select throws_ok(
  $$insert into public.user_results (user_id, chosen_role)
    values ('00000000-0000-0000-0000-00000000000a', 'dev')
    on conflict (user_id) do update set chosen_role = excluded.chosen_role$$,
  '42501', null, 'user B cannot overwrite user A''s row'
);
select throws_ok(
  'delete from public.user_results', '42501', null,
  'nobody deletes through the API'
);
update public.user_results set chosen_role = 'dev';
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
select is(
  (select chosen_role from public.user_results), 'data',
  'user B cannot change user A''s row'
);

-- Signed out.
reset role;
set local role anon;
select throws_ok(
  'select * from public.user_results', '42501', null,
  'a signed-out client cannot read the table'
);

-- Deleting the account.
reset role;
delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
select is(
  (select count(*)::int from public.user_results), 0,
  'deleting the account deletes the row'
);

select * from finish();
rollback;
