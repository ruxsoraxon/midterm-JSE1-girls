alter table public.listings
  add column if not exists photo_urls text[] not null default '{}';

alter table public.listings
  drop constraint if exists listings_max_five_photos;

alter table public.listings
  add constraint listings_max_five_photos check (cardinality(photo_urls) <= 5);

grant select (photo_urls) on public.listings to anon;

create or replace view public.public_listings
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
  created_at,
  photo_urls
from public.listings
where is_published and is_available;

grant select on public.public_listings to anon, authenticated;

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'listing-photos',
  'listing-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

create policy "Public can view listing photos"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'listing-photos');

create policy "Landlords can upload their own listing photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_current_user_landlord())
  );

create policy "Landlords can update their own listing photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_current_user_landlord())
  );

create policy "Landlords can delete their own listing photos"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.is_current_user_landlord())
  );
