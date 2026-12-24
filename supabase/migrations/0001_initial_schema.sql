-- Snapmap: initial database schema
-- Tables, indexes, Row Level Security, functions, the photo storage bucket
-- and the starting categories.
-- Run once in the Supabase dashboard: SQL Editor > New query > paste > Run.

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
create extension if not exists postgis with schema extensions;  -- geography type, distance queries
create extension if not exists pg_trgm with schema extensions;  -- similar-name search

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

-- One profile per user. Created automatically when the user signs up.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text check (char_length(display_name) between 2 and 40),
  bio text check (char_length(bio) <= 160),
  avatar_path text,
  created_at timestamptz not null default now()
);

-- POI categories. marker_hue is the Google Maps marker colour (0-360).
create table public.categories (
  id smallint generated always as identity primary key,
  name text not null unique,
  marker_hue smallint not null check (marker_hue between 0 and 359)
);

-- Points of interest. created_by becomes NULL when the creator deletes
-- their account, so the POI stays on the map without the creator's name.
create table public.pois (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 80),
  description text check (char_length(description) <= 500),
  category_id smallint not null references public.categories (id),
  location extensions.geography (point, 4326) not null,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create index pois_location_idx on public.pois using gist (location);
create index pois_category_idx on public.pois (category_id);
create index pois_name_trgm_idx on public.pois using gin (lower(name) extensions.gin_trgm_ops);

-- A post is one upload: a caption and 1-10 photos of one POI.
create table public.posts (
  id uuid primary key default gen_random_uuid(),
  poi_id uuid not null references public.pois (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  caption text check (char_length(caption) <= 300),
  created_at timestamptz not null default now()
);

create index posts_poi_idx on public.posts (poi_id, created_at desc);
create index posts_user_idx on public.posts (user_id, created_at desc);

-- The photos of a post. storage_path points to the file in the "photos" bucket.
create table public.post_photos (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts (id) on delete cascade,
  storage_path text not null unique,
  sort_order smallint not null default 0 check (sort_order between 0 and 9),
  created_at timestamptz not null default now()
);

create index post_photos_post_idx on public.post_photos (post_id, sort_order);

-- Reports of a POI or a photo. A user can report the same item only once.
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  poi_id uuid references public.pois (id) on delete cascade,
  photo_id uuid references public.post_photos (id) on delete cascade,
  reason text not null check (reason in ('inappropriate', 'spam', 'copyright', 'wrong_location')),
  details text check (char_length(details) <= 300),
  created_at timestamptz not null default now(),
  constraint reports_one_target check (num_nonnulls(poi_id, photo_id) = 1),
  constraint reports_unique_poi unique (reporter_id, poi_id),
  constraint reports_unique_photo unique (reporter_id, photo_id)
);

-- ---------------------------------------------------------------------------
-- Row Level Security: everyone can read public content; users can only
-- change their own rows.
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.pois enable row level security;
alter table public.posts enable row level security;
alter table public.post_photos enable row level security;
alter table public.reports enable row level security;

create policy "Profiles are visible to everyone"
  on public.profiles for select to anon, authenticated using (true);
create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "Categories are visible to everyone"
  on public.categories for select to anon, authenticated using (true);

create policy "POIs are visible to everyone"
  on public.pois for select to anon, authenticated using (true);
create policy "Signed-in users can add POIs"
  on public.pois for insert to authenticated
  with check ((select auth.uid()) = created_by);
create policy "Users can edit their own POIs"
  on public.pois for update to authenticated
  using ((select auth.uid()) = created_by) with check ((select auth.uid()) = created_by);
create policy "Users can delete their own POIs"
  on public.pois for delete to authenticated
  using ((select auth.uid()) = created_by);

create policy "Posts are visible to everyone"
  on public.posts for select to anon, authenticated using (true);
create policy "Signed-in users can add posts"
  on public.posts for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "Users can edit their own posts"
  on public.posts for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users can delete their own posts"
  on public.posts for delete to authenticated
  using ((select auth.uid()) = user_id);

create policy "Photos are visible to everyone"
  on public.post_photos for select to anon, authenticated using (true);
create policy "Users can add photos to their own posts"
  on public.post_photos for insert to authenticated
  with check (exists (
    select 1 from public.posts p
    where p.id = post_id and p.user_id = (select auth.uid())
  ));
create policy "Users can delete photos of their own posts"
  on public.post_photos for delete to authenticated
  using (exists (
    select 1 from public.posts p
    where p.id = post_id and p.user_id = (select auth.uid())
  ));

create policy "Users can send reports"
  on public.reports for insert to authenticated
  with check ((select auth.uid()) = reporter_id);
create policy "Users can see their own reports"
  on public.reports for select to authenticated
  using ((select auth.uid()) = reporter_id);

-- ---------------------------------------------------------------------------
-- New user -> profile row
-- ---------------------------------------------------------------------------
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := trim(new.raw_user_meta_data ->> 'display_name');
begin
  insert into public.profiles (id, display_name)
  values (new.id, case when char_length(v_name) between 2 and 40 then v_name end);
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Functions called from the app (supabase.rpc)
-- ---------------------------------------------------------------------------

-- POIs around a point, with search, category filter, sorting and paging.
-- p_sort: 'nearest' (default), 'newest' or 'most_photos'.
create function public.nearby_pois(
  p_lat double precision,
  p_lng double precision,
  p_radius_m integer default 10000,
  p_category_ids integer[] default null,
  p_search text default null,
  p_sort text default 'nearest',
  p_limit integer default 20,
  p_offset integer default 0
)
returns table (
  id uuid,
  name text,
  description text,
  category_id smallint,
  category_name text,
  marker_hue smallint,
  lat double precision,
  lng double precision,
  distance_m double precision,
  photo_count bigint,
  cover_photo_path text,
  created_at timestamptz
)
language sql
stable
set search_path = public, extensions
as $$
  with origin as (
    select st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography as g
  )
  select
    p.id,
    p.name,
    p.description,
    p.category_id,
    c.name,
    c.marker_hue,
    st_y(p.location::geometry),
    st_x(p.location::geometry),
    st_distance(p.location, o.g),
    ph.photo_count,
    ph.cover_photo_path,
    p.created_at
  from pois p
  join categories c on c.id = p.category_id
  cross join origin o
  left join lateral (
    select
      count(*) as photo_count,
      (array_agg(pp.storage_path order by po.created_at desc, pp.sort_order))[1] as cover_photo_path
    from posts po
    join post_photos pp on pp.post_id = po.id
    where po.poi_id = p.id
  ) ph on true
  where st_dwithin(p.location, o.g, least(greatest(p_radius_m, 100), 50000))
    and (coalesce(cardinality(p_category_ids), 0) = 0 or p.category_id = any (p_category_ids))
    and (coalesce(trim(p_search), '') = '' or p.name ilike '%' || trim(p_search) || '%')
  order by
    case when p_sort = 'newest' then p.created_at end desc nulls last,
    case when p_sort = 'most_photos' then ph.photo_count end desc nulls last,
    st_distance(p.location, o.g)
  limit least(greatest(p_limit, 1), 100)
  offset greatest(p_offset, 0);
$$;

-- POIs with a similar name within p_within_m metres (duplicate warning).
create function public.similar_pois(
  p_name text,
  p_lat double precision,
  p_lng double precision,
  p_within_m integer default 50
)
returns table (id uuid, name text, distance_m double precision)
language sql
stable
set search_path = public, extensions
as $$
  with origin as (
    select st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography as g
  )
  select p.id, p.name, st_distance(p.location, o.g) as distance_m
  from pois p
  cross join origin o
  where st_dwithin(p.location, o.g, p_within_m)
    and (lower(p.name) = lower(trim(p_name))
         or similarity(lower(p.name), lower(trim(p_name))) >= 0.4)
  order by distance_m
  limit 5;
$$;

-- Creates a POI for the signed-in user and returns its id.
create function public.create_poi(
  p_name text,
  p_category_id integer,
  p_lat double precision,
  p_lng double precision,
  p_description text default null
)
returns uuid
language sql
volatile
set search_path = public, extensions
as $$
  insert into pois (name, description, category_id, location, created_by)
  values (
    trim(p_name),
    nullif(trim(p_description), ''),
    p_category_id,
    st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
    auth.uid()
  )
  returning id;
$$;

-- Photos of a POI with the uploader's name, newest first in the app.
create view public.poi_photos
with (security_invoker = true)
as
select
  pp.id as photo_id,
  pp.storage_path,
  pp.sort_order,
  po.id as post_id,
  po.poi_id,
  po.caption,
  po.created_at,
  po.user_id,
  pr.display_name as uploader_name
from public.post_photos pp
join public.posts po on po.id = pp.post_id
left join public.profiles pr on pr.id = po.user_id;

-- ---------------------------------------------------------------------------
-- Privileges for the API roles (Row Level Security still applies)
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.categories, public.pois, public.posts,
  public.post_photos, public.poi_photos to anon, authenticated;
grant update on public.profiles to authenticated;
grant insert, update, delete on public.pois, public.posts to authenticated;
grant insert, delete on public.post_photos to authenticated;
grant select, insert on public.reports to authenticated;
grant execute on function public.nearby_pois(double precision, double precision, integer,
  integer[], text, text, integer, integer) to anon, authenticated;
grant execute on function public.similar_pois(text, double precision, double precision, integer)
  to anon, authenticated;
revoke execute on function public.create_poi(text, integer, double precision, double precision, text)
  from public, anon;
grant execute on function public.create_poi(text, integer, double precision, double precision, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Storage: public "photos" bucket. Files go in a folder named after the
-- user's id (<user id>/...), and only that user can upload, change or
-- delete them.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "Users can upload photos to their own folder"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid()::text));
create policy "Users can read their own photo files"
  on storage.objects for select to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid()::text));
create policy "Users can replace their own photo files"
  on storage.objects for update to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid()::text));
create policy "Users can delete their own photo files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (storage.foldername(name))[1] = (select auth.uid()::text));

-- ---------------------------------------------------------------------------
-- Starting categories
-- ---------------------------------------------------------------------------
insert into public.categories (name, marker_hue) values
  ('Nature', 120),
  ('Urban', 210),
  ('Architecture', 270),
  ('Food', 0),
  ('Sunset', 30);
