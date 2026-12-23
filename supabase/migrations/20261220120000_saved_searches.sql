-- Saved searches for the Search preferences screen. Each row belongs to one
-- signed-in account and is only visible to that account. The campus is kept by
-- ID, so it follows the shared campus catalog instead of copying it.
create table public.saved_searches (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 60),
  query_text text not null default '' check (length(query_text) <= 200),
  max_monthly_rent_uzs bigint
    check (max_monthly_rent_uzs is null or max_monthly_rent_uzs > 0),
  audience text
    check (audience is null or audience in ('students_welcome', 'girls', 'boys')),
  campus_id uuid references public.university_campuses (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index saved_searches_user_idx
  on public.saved_searches (user_id, created_at desc);

create function public.set_saved_search_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger set_saved_search_updated_at
  before update on public.saved_searches
  for each row execute function public.set_saved_search_updated_at();

alter table public.saved_searches enable row level security;

create policy "Users read their own saved searches"
  on public.saved_searches for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users create their own saved searches"
  on public.saved_searches for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update their own saved searches"
  on public.saved_searches for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete their own saved searches"
  on public.saved_searches for delete to authenticated
  using ((select auth.uid()) = user_id);

-- Signed-out visitors get nothing. The owner and the times are set by the
-- database, so the client can only write the search fields.
revoke all on public.saved_searches from anon, authenticated;
grant select, delete on public.saved_searches to authenticated;
grant insert (name, query_text, max_monthly_rent_uzs, audience, campus_id)
  on public.saved_searches to authenticated;
grant update (name, query_text, max_monthly_rent_uzs, audience, campus_id)
  on public.saved_searches to authenticated;
