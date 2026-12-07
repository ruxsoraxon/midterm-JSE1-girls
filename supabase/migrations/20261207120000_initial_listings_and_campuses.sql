create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'student'
    check (role in ('student', 'landlord')),
  display_name text not null,
  phone text,
  avatar_path text,
  is_verified boolean not null default false,
  created_at timestamptz not null default now(),
  constraint landlord_profiles_require_phone check (
    role <> 'landlord'
    or (phone is not null and length(trim(phone)) > 0)
  )
);

create table public.listings (
  id uuid primary key default gen_random_uuid(),
  landlord_id uuid not null references public.profiles (id),
  title text not null,
  description text not null default '',
  district text not null,
  address text not null,
  monthly_rent_uzs bigint not null check (monthly_rent_uzs > 0),
  room_count integer not null check (room_count > 0),
  property_type text not null
    check (property_type in ('Apartment', 'Private Room', 'Shared Room')),
  amenities text[] not null default '{}',
  is_available boolean not null default true,
  is_published boolean not null default false,
  latitude double precision,
  longitude double precision,
  audience text not null default 'students_welcome'
    check (audience in ('students_welcome', 'girls', 'boys')),
  created_at timestamptz not null default now(),
  constraint listings_coordinate_pair check (
    (latitude is null and longitude is null)
    or (
      latitude is not null
      and longitude is not null
      and latitude between -90 and 90
      and longitude between -180 and 180
    )
  ),
  constraint published_listings_have_coordinates check (
    not is_published or (latitude is not null and longitude is not null)
  ),
  constraint listings_id_landlord_unique unique (id, landlord_id)
);

create table public.universities (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  source_url text not null
);

create table public.university_campuses (
  id uuid primary key default gen_random_uuid(),
  university_id uuid not null
    references public.universities (id) on delete cascade,
  name text not null,
  address text not null,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  is_active boolean not null default true,
  coordinate_source_url text not null,
  verified_at date not null,
  constraint university_campuses_name_unique unique (university_id, name)
);

create index listings_discovery_idx
  on public.listings (is_published, is_available, created_at desc);
create index listings_landlord_idx on public.listings (landlord_id);
create index university_campuses_active_idx
  on public.university_campuses (is_active, university_id);

create function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, role, display_name)
  values (
    new.id,
    'student',
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
      split_part(coalesce(new.email, 'Student'), '@', 1)
    )
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

create function public.is_current_user_landlord()
returns boolean
language sql
security definer
set search_path = ''
stable
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'landlord'
  );
$$;

revoke all on function public.is_current_user_landlord() from public, anon;
grant execute on function public.is_current_user_landlord() to authenticated;

create function public.validate_listing_publication()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.is_published then
    if new.latitude is null or new.longitude is null then
      raise exception 'Published listings require coordinates.';
    end if;
    if not exists (
      select 1
      from public.profiles
      where id = new.landlord_id
        and phone is not null
        and length(trim(phone)) > 0
    ) then
      raise exception 'A landlord contact phone is required to publish.';
    end if;
  end if;
  return new;
end;
$$;

create trigger validate_listing_publication
  before insert or update of is_published, latitude, longitude, landlord_id
  on public.listings
  for each row execute function public.validate_listing_publication();

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.universities enable row level security;
alter table public.university_campuses enable row level security;

create policy "Users read their own profile"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);

create policy "Users create their own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);

create policy "Users update their own contact profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create policy "Public can read published available listings"
  on public.listings for select to anon, authenticated
  using (is_published and is_available);

create policy "Owners can read their listings"
  on public.listings for select to authenticated
  using ((select auth.uid()) = landlord_id);

create policy "Owners can create listings"
  on public.listings for insert to authenticated
  with check (
    (select auth.uid()) = landlord_id
    and (select public.is_current_user_landlord())
  );

create policy "Owners can update their listings"
  on public.listings for update to authenticated
  using ((select auth.uid()) = landlord_id)
  with check (
    (select auth.uid()) = landlord_id
    and (select public.is_current_user_landlord())
  );

create policy "Public can read universities"
  on public.universities for select to anon, authenticated
  using (true);

create policy "Public can read active campuses"
  on public.university_campuses for select to anon, authenticated
  using (is_active);

revoke all on public.profiles from anon, authenticated;
grant select (id, role, display_name, avatar_path, is_verified, created_at)
  on public.profiles to anon, authenticated;
grant select (phone), update (display_name, phone, avatar_path)
  on public.profiles to authenticated;
grant insert (id, display_name, phone, avatar_path)
  on public.profiles to authenticated;

grant select (
  id, landlord_id, title, description, district, monthly_rent_uzs,
  address, room_count, property_type, amenities, is_available, latitude, longitude,
  audience, created_at
) on public.listings to anon;
grant select, insert, update on public.listings to authenticated;
grant select on public.universities, public.university_campuses
  to anon, authenticated;

create view public.public_landlord_profiles
with (security_barrier = true)
as
select id, display_name, avatar_path, is_verified, created_at
from public.profiles
where role = 'landlord';

grant select on public.public_landlord_profiles to anon, authenticated;

create function public.get_listing_contact_phone(listing_uuid uuid)
returns text
language sql
security definer
set search_path = ''
stable
as $$
  select profile.phone
  from public.listings as listing
  join public.profiles as profile on profile.id = listing.landlord_id
  where listing.id = listing_uuid
    and listing.is_published
    and auth.uid() is not null
  limit 1;
$$;

revoke all on function public.get_listing_contact_phone(uuid) from public, anon;
grant execute on function public.get_listing_contact_phone(uuid) to authenticated;

create view public.public_listings
with (security_barrier = true)
as
select
  id,
  landlord_id,
  title,
  description,
  district,
  address,
  monthly_rent_uzs,
  room_count,
  property_type,
  amenities,
  is_available,
  latitude,
  longitude,
  audience,
  created_at
from public.listings
where is_published and is_available;

grant select on public.public_listings to anon, authenticated;
