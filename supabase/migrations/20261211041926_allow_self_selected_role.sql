-- Users choose student or landlord themselves. There is no approval step:
-- students judge landlords by the trust badge (active posting count).
grant update (role) on public.profiles to authenticated;