alter table public.profiles
  add column requested_role text not null default 'student'
    check (requested_role in ('student', 'landlord'));

grant select (requested_role), update (requested_role)
  on public.profiles to authenticated;