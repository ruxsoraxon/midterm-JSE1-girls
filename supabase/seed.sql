insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at, is_sso_user
)
values
  (
    '30000000-0000-0000-0000-000000000001',
    'authenticated',
    'authenticated',
    'landlord@example.invalid',
    '',
    '2026-12-07T12:00:00Z',
    '{"provider":"email","providers":["email"]}',
    '{"display_name":"Sample Landlord"}',
    '2026-12-07T12:00:00Z',
    '2026-12-07T12:00:00Z',
    false
  ),
  (
    '30000000-0000-0000-0000-000000000002',
    'authenticated',
    'authenticated',
    'student@example.invalid',
    '',
    '2026-12-07T12:00:00Z',
    '{"provider":"email","providers":["email"]}',
    '{"display_name":"Sample Student"}',
    '2026-12-07T12:00:00Z',
    '2026-12-07T12:00:00Z',
    false
  )
on conflict (id) do update
set email = excluded.email,
    raw_app_meta_data = excluded.raw_app_meta_data,
    raw_user_meta_data = excluded.raw_user_meta_data,
    updated_at = excluded.updated_at;

insert into public.profiles (id, role, display_name, phone)
values
  (
    '30000000-0000-0000-0000-000000000001',
    'landlord',
    'Sample Landlord',
    '+998 90 000 00 01'
  ),
  (
    '30000000-0000-0000-0000-000000000002',
    'student',
    'Sample Student',
    '+998 90 000 00 02'
  )
on conflict (id) do update
set role = excluded.role,
    display_name = excluded.display_name,
    phone = excluded.phone;

insert into public.listings (
  id, landlord_id, title, description, district, address,
  monthly_rent_uzs, room_count, property_type, amenities,
  is_available, is_published, latitude, longitude, audience, created_at
)
values
  (
    '40000000-0000-0000-0000-000000000001',
    '30000000-0000-0000-0000-000000000001',
    'Sample room near campus',
    'A furnished room for local development and repository testing.',
    'Yunusobod',
    'Sample address, Tashkent',
    2500000,
    1,
    'Private Room',
    array['Wi-Fi', 'Study Desk'],
    true,
    true,
    41.3407,
    69.2878,
    'students_welcome',
    '2026-12-07T12:00:00Z'
  ),
  (
    '40000000-0000-0000-0000-000000000002',
    '30000000-0000-0000-0000-000000000001',
    'Unpublished sample listing',
    'A draft fixture that must not appear in public reads.',
    'Mirzo-Ulugbek',
    'Another sample address, Tashkent',
    3000000,
    2,
    'Apartment',
    array['Wi-Fi'],
    true,
    false,
    null,
    null,
    'girls',
    '2026-12-07T12:00:00Z'
  )
on conflict (id) do update
set landlord_id = excluded.landlord_id,
    title = excluded.title,
    description = excluded.description,
    district = excluded.district,
    address = excluded.address,
    monthly_rent_uzs = excluded.monthly_rent_uzs,
    room_count = excluded.room_count,
    property_type = excluded.property_type,
    amenities = excluded.amenities,
    is_available = excluded.is_available,
    is_published = excluded.is_published,
    latitude = excluded.latitude,
    longitude = excluded.longitude,
    audience = excluded.audience,
    created_at = excluded.created_at;

insert into public.universities (id, name, source_url)
values
  (
    '10000000-0000-0000-0000-000000000001',
    'Westminster International University in Tashkent',
    'https://wiut.uz/contact-us'
  ),
  (
    '10000000-0000-0000-0000-000000000002',
    'Tashkent University of Information Technologies named after Muhammad al-Khwarizmi',
    'https://tuit.uz/contact'
  )
on conflict (id) do update
set name = excluded.name, source_url = excluded.source_url;

insert into public.university_campuses (
  id, university_id, name, address, latitude, longitude,
  coordinate_source_url, verified_at
)
values
  (
    '20000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001',
    'Main campus',
    '12 Istiqbol Street, Tashkent',
    41.3066075,
    69.2818177,
    'https://www.openstreetmap.org/relation/1752810',
    '2026-12-07'
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    '10000000-0000-0000-0000-000000000002',
    'Main campus',
    '108 Amir Temur Avenue, Tashkent',
    41.3407064,
    69.2878405,
    'https://www.openstreetmap.org/way/98817542',
    '2026-12-07'
  )
on conflict (id) do update
set university_id = excluded.university_id,
    name = excluded.name,
    address = excluded.address,
    latitude = excluded.latitude,
    longitude = excluded.longitude,
    coordinate_source_url = excluded.coordinate_source_url,
    verified_at = excluded.verified_at;

-- These two campuses have official address sources and mapped OpenStreetMap
-- campus points. Review attribution and the supported-campus list before
-- adding more seed records.
