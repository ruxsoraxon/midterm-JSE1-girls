-- Row-level security of public.saved_searches: only students who finished role
-- selection can use saved searches, and only their own.
-- Run with `supabase test db`.
begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(20);

-- A profile is created for each account by the on_auth_user_created trigger.
insert into auth.users (id, email) values
  ('a0000000-0000-0000-0000-000000000001', 'student@test.invalid'),
  ('a0000000-0000-0000-0000-000000000002', 'other-student@test.invalid'),
  ('a0000000-0000-0000-0000-000000000003', 'landlord@test.invalid'),
  ('a0000000-0000-0000-0000-000000000004', 'unselected@test.invalid');

update public.profiles set role_selected = true
where id in (
  'a0000000-0000-0000-0000-000000000001',
  'a0000000-0000-0000-0000-000000000002'
);
update public.profiles
set role = 'landlord', phone = '+998 90 000 00 03', role_selected = true
where id = 'a0000000-0000-0000-0000-000000000003';

-- Rows that exist whatever the policies say, for example from before an
-- account changed its role.
insert into public.saved_searches (id, user_id, name) values
  ('b0000000-0000-0000-0000-000000000002',
   'a0000000-0000-0000-0000-000000000002', 'Other student'),
  ('b0000000-0000-0000-0000-000000000003',
   'a0000000-0000-0000-0000-000000000003', 'Landlord'),
  ('b0000000-0000-0000-0000-000000000004',
   'a0000000-0000-0000-0000-000000000004', 'Unselected');

select is(
  (select role || ' ' || role_selected from public.profiles
   where id = 'a0000000-0000-0000-0000-000000000004'),
  'student false',
  'a new account starts as an unselected student'
);

-- Student with a selected role -----------------------------------------------
set local role authenticated;
set local "request.jwt.claims" =
  '{"sub": "a0000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select lives_ok(
  $$insert into public.saved_searches (name) values ('Mine')$$,
  'a student can create a saved search'
);
select results_eq(
  $$select name from public.saved_searches$$,
  array['Mine'],
  'a student reads only their own saved searches'
);
select results_eq(
  $$update public.saved_searches set name = 'Renamed' returning name$$,
  array['Renamed'],
  'a student updates only their own saved searches'
);
select throws_ok(
  $$insert into public.saved_searches (user_id, name)
    values ('a0000000-0000-0000-0000-000000000002', 'Not mine')$$,
  '42501', null,
  'a student can not create a saved search for someone else'
);
select lives_ok(
  $$insert into public.saved_searches (name, query_text)
    values ('Longest', repeat('a', 200))$$,
  'a search text of 200 characters is accepted'
);
select throws_ok(
  $$insert into public.saved_searches (name, query_text)
    values ('Too long', repeat('a', 201))$$,
  '23514', null,
  'a search text of 201 characters is rejected'
);
select results_eq(
  $$with removed as (delete from public.saved_searches returning 1)
    select count(*)::int from removed$$,
  array[2],
  'a student deletes only their own saved searches'
);

-- Landlord ---------------------------------------------------------------------
set local "request.jwt.claims" =
  '{"sub": "a0000000-0000-0000-0000-000000000003", "role": "authenticated"}';

select throws_ok(
  $$insert into public.saved_searches (name) values ('Nope')$$,
  '42501', null,
  'a landlord can not create a saved search'
);
select is_empty(
  $$select id from public.saved_searches$$,
  'a landlord reads no saved searches'
);
select is_empty(
  $$update public.saved_searches set name = 'Nope' returning id$$,
  'a landlord updates no saved searches'
);
select is_empty(
  $$delete from public.saved_searches returning id$$,
  'a landlord deletes no saved searches'
);

-- Account that has not finished role selection ----------------------------------
set local "request.jwt.claims" =
  '{"sub": "a0000000-0000-0000-0000-000000000004", "role": "authenticated"}';

select throws_ok(
  $$insert into public.saved_searches (name) values ('Nope')$$,
  '42501', null,
  'an unselected account can not create a saved search'
);
select is_empty(
  $$select id from public.saved_searches$$,
  'an unselected account reads no saved searches'
);
select is_empty(
  $$update public.saved_searches set name = 'Nope' returning id$$,
  'an unselected account updates no saved searches'
);
select is_empty(
  $$delete from public.saved_searches returning id$$,
  'an unselected account deletes no saved searches'
);

-- The same account after it chose the student role.
update public.profiles set role = 'student', role_selected = true
where id = 'a0000000-0000-0000-0000-000000000004';
select lives_ok(
  $$insert into public.saved_searches (name) values ('Now allowed')$$,
  'finishing role selection as a student gives access'
);

-- Signed out ---------------------------------------------------------------------
set local role anon;
set local "request.jwt.claims" = '{"role": "anon"}';

select throws_ok(
  $$select id from public.saved_searches$$,
  '42501', null,
  'a signed-out visitor can not read saved searches'
);
select throws_ok(
  $$insert into public.saved_searches (name) values ('Nope')$$,
  '42501', null,
  'a signed-out visitor can not create a saved search'
);

-- Nothing above touched the rows of the other accounts.
reset role;
select results_eq(
  $$select name from public.saved_searches
    where id in (
      'b0000000-0000-0000-0000-000000000002',
      'b0000000-0000-0000-0000-000000000003',
      'b0000000-0000-0000-0000-000000000004'
    ) order by name$$,
  array['Landlord', 'Other student', 'Unselected'],
  'rows of other accounts are unchanged'
);

select * from finish();
rollback;
