-- Users choose student or landlord themselves. There is no approval step:
-- students judge landlords by the trust badge (active posting count).
-- role_selected records whether the person has finished the role step, so
-- someone who confirms their email later is sent back to it after signing in.
alter table public.profiles
  add column role_selected boolean not null default true;

-- Profiles that already exist count as selected; new ones start unselected.
alter table public.profiles
  alter column role_selected set default false;

grant select (role_selected), update (role, role_selected)
  on public.profiles to authenticated;