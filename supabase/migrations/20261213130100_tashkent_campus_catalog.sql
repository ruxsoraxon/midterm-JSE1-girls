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
  ),
  (
    '10000000-0000-0000-0000-000000000003',
    'New Uzbekistan University',
    'https://newuu.uz/en/contacts'
  ),
  (
    '10000000-0000-0000-0000-000000000004',
    'Inha University in Tashkent',
    'https://inha.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000005',
    'Turin Polytechnic University in Tashkent',
    'https://turin.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000006',
    'National University of Uzbekistan',
    'https://nuu.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000007',
    'Tashkent State University of Economics',
    'https://tsue.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000008',
    'Tashkent State University of Law',
    'https://tsul.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000009',
    'University of World Economy and Diplomacy',
    'https://uwed.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000010',
    'Central Asian University in Tashkent',
    'https://centralasian.uz/'
  ),
  (
    '10000000-0000-0000-0000-000000000011',
    'Islom Karimov Tashkent State Technical University',
    'https://tdtu.uz/'
  )
on conflict (id) do update
set name = excluded.name,
    source_url = excluded.source_url;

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
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    '10000000-0000-0000-0000-000000000002',
    'Main campus',
    '108 Amir Temur Avenue, Tashkent',
    41.3407064,
    69.2878405,
    'https://www.openstreetmap.org/way/98817542',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000003',
    '10000000-0000-0000-0000-000000000003',
    'Main campus',
    '1 Movarounnahr Street, Mirzo Ulugbek District, Tashkent',
    41.3160585,
    69.2956394,
    'https://www.openstreetmap.org/way/88367383',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000004',
    '10000000-0000-0000-0000-000000000004',
    'Main campus',
    '9 Ziyolilar Street, Mirzo Ulugbek District, Tashkent',
    41.3382118,
    69.3346392,
    'https://www.openstreetmap.org/way/1507999905',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000005',
    '10000000-0000-0000-0000-000000000005',
    'Main campus',
    '17 Kichik Halqa Yoli, Olmazor District, Tashkent',
    41.3520249,
    69.2220966,
    'https://www.openstreetmap.org/way/341828486',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000006',
    '10000000-0000-0000-0000-000000000006',
    'Main campus',
    '4 Universitet Street, Olmazor District, Tashkent',
    41.3504825,
    69.2042716,
    'https://www.openstreetmap.org/way/1501491817',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000007',
    '10000000-0000-0000-0000-000000000007',
    'Main campus',
    '49 Islom Karimov Street, Tashkent',
    41.3089159,
    69.2491520,
    'https://www.openstreetmap.org/relation/20276574',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000008',
    '10000000-0000-0000-0000-000000000008',
    'Main campus',
    '35 Sayilgoh Street, Tashkent',
    41.3109060,
    69.2775184,
    'https://www.openstreetmap.org/way/83581464',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000009',
    '10000000-0000-0000-0000-000000000009',
    'Main campus',
    '54 Mustaqillik Avenue, Tashkent',
    41.3240576,
    69.3209825,
    'https://www.openstreetmap.org/way/130006920',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000010',
    '10000000-0000-0000-0000-000000000010',
    'Main campus',
    '264 Milliy Bog Street, Yashnobod District, Tashkent',
    41.3276401,
    69.4278325,
    'https://www.openstreetmap.org/way/1031957069',
    '2026-12-13'
  ),
  (
    '20000000-0000-0000-0000-000000000011',
    '10000000-0000-0000-0000-000000000011',
    'Main campus',
    '2 Universitet Street, Olmazor District, Tashkent',
    41.3532453,
    69.2051584,
    'https://www.openstreetmap.org/way/1501506144',
    '2026-12-13'
  )
on conflict (id) do update
set university_id = excluded.university_id,
    name = excluded.name,
    address = excluded.address,
    latitude = excluded.latitude,
    longitude = excluded.longitude,
    coordinate_source_url = excluded.coordinate_source_url,
    verified_at = excluded.verified_at;
