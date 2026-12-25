create table public.landlord_reviews (
  id uuid primary key default gen_random_uuid(),
  landlord_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  author_name text not null,
  rating smallint not null check (rating between 1 and 5),
  review_text text not null check (length(trim(review_text)) > 0),
  created_at timestamptz not null default now(),
  constraint landlord_reviews_one_per_student
    unique (landlord_id, student_id),
  constraint landlord_reviews_no_self_review check (landlord_id <> student_id)
);

create index landlord_reviews_landlord_idx
  on public.landlord_reviews (landlord_id, created_at desc);

create function public.set_landlord_review_author()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.student_id <> auth.uid() then
    raise exception 'A review must be submitted by the signed-in student.';
  end if;
  if new.landlord_id = auth.uid() then
    raise exception 'Landlords cannot review their own account.';
  end if;
  if not exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'student'
      and role_selected
  ) then
    raise exception 'Only students can submit landlord reviews.';
  end if;
  if not exists (
    select 1
    from public.profiles
    where id = new.landlord_id
      and role = 'landlord'
  ) then
    raise exception 'Reviews must target a landlord account.';
  end if;
  select display_name
  into new.author_name
  from public.profiles
  where id = auth.uid();
  return new;
end;
$$;

revoke all on function public.set_landlord_review_author()
  from public, anon, authenticated;

create trigger set_landlord_review_author
  before insert on public.landlord_reviews
  for each row execute function public.set_landlord_review_author();

alter table public.landlord_reviews enable row level security;

create policy "Anyone can read landlord reviews"
  on public.landlord_reviews for select to anon, authenticated
  using (true);

create policy "Students can submit one review per landlord"
  on public.landlord_reviews for insert to authenticated
  with check (
    student_id = (select auth.uid())
    and landlord_id <> (select auth.uid())
    and exists (
      select 1
      from public.profiles
      where id = (select auth.uid())
        and role = 'student'
        and role_selected
    )
  );

revoke all on public.landlord_reviews from anon, authenticated;
grant insert (landlord_id, rating, review_text)
  on public.landlord_reviews to authenticated;

create view public.public_landlord_reviews
with (security_barrier = true)
as
select id, landlord_id, author_name, rating, review_text, created_at
from public.landlord_reviews;

grant select on public.public_landlord_reviews to anon, authenticated;

create table public.listing_reports (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  reporter_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  reason text not null check (length(trim(reason)) > 0),
  details text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'in_review', 'resolved', 'dismissed')),
  created_at timestamptz not null default now()
);

create index listing_reports_reporter_idx
  on public.listing_reports (reporter_id, created_at desc);

-- Existing environments may already contain repeated reports. Keep the
-- newest row for each reporter/listing pair before enforcing uniqueness.
with duplicate_report_rows as (
  select id,
    row_number() over (
      partition by reporter_id, listing_id
      order by created_at desc, id desc
    ) as duplicate_number
  from public.listing_reports
)
delete from public.listing_reports
where id in (
  select id
  from duplicate_report_rows
  where duplicate_number > 1
);

alter table public.listing_reports
  add constraint listing_reports_reporter_listing_unique
  unique (reporter_id, listing_id);

alter table public.listing_reports enable row level security;

create policy "Students can read their own listing reports"
  on public.listing_reports for select to authenticated
  using (
    reporter_id = (select auth.uid())
    and exists (
      select 1
      from public.profiles
      where id = (select auth.uid())
        and role = 'student'
        and role_selected
    )
  );

create policy "Students can report listings"
  on public.listing_reports for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and exists (
      select 1
      from public.profiles
      where id = (select auth.uid())
        and role = 'student'
        and role_selected
    )
  );

revoke all on public.listing_reports from anon, authenticated;
grant select (id, listing_id, reporter_id, reason, details, status, created_at),
  insert (listing_id, reason, details)
  on public.listing_reports to authenticated;
