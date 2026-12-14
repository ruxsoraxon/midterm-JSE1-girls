create table public.saved_listings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  listing_id uuid not null
    references public.listings (id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint saved_listings_user_listing_unique unique (user_id, listing_id)
);

create index saved_listings_user_idx
  on public.saved_listings (user_id, created_at desc);

alter table public.saved_listings enable row level security;

create policy "Users can read their own saved listings"
  on public.saved_listings for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can save listings"
  on public.saved_listings for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can unsave their own listings"
  on public.saved_listings for delete to authenticated
  using ((select auth.uid()) = user_id);

revoke all on public.saved_listings from anon, authenticated;
grant select, insert, delete on public.saved_listings to authenticated;

create table public.viewing_requests (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null
    references public.listings (id) on delete cascade,
  student_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  student_name text not null
    check (length(trim(student_name)) >= 2),
  preferred_time text not null
    check (length(trim(preferred_time)) >= 3),
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now()
);

create index viewing_requests_student_idx
  on public.viewing_requests (student_id, created_at desc);

alter table public.viewing_requests enable row level security;

create policy "Students can read their own viewing requests"
  on public.viewing_requests for select to authenticated
  using ((select auth.uid()) = student_id);

create policy "Students with a phone number can submit viewing requests"
  on public.viewing_requests for insert to authenticated
  with check (
    (select auth.uid()) = student_id
    and exists (
      select 1
      from public.profiles
      where id = (select auth.uid())
        and role = 'student'
        and phone is not null
        and length(trim(phone)) > 0
    )
  );

revoke all on public.viewing_requests from anon, authenticated;
grant select, insert on public.viewing_requests to authenticated;