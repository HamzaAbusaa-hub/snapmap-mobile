-- Snapmap migration 0003: read one POI by id, for the POI details screen.
-- Returns the same place columns as nearby_pois (without the distance),
-- plus the creator's display name (null when the creator deleted their
-- account). Runs with the caller's rights, so the normal RLS rules apply.

create function public.poi_details(p_id uuid)
returns table (
  id uuid,
  name text,
  description text,
  category_id smallint,
  category_name text,
  marker_hue smallint,
  lat double precision,
  lng double precision,
  photo_count bigint,
  creator_name text,
  created_at timestamptz
)
language sql
stable
set search_path = public, extensions
as $$
  select
    p.id,
    p.name,
    p.description,
    p.category_id,
    c.name,
    c.marker_hue,
    st_y(p.location::geometry),
    st_x(p.location::geometry),
    (
      select count(*)
      from post_photos pp
      join posts po on po.id = pp.post_id
      where po.poi_id = p.id
    ),
    pr.display_name,
    p.created_at
  from pois p
  join categories c on c.id = p.category_id
  left join profiles pr on pr.id = p.created_by
  where p.id = p_id;
$$;

grant execute on function public.poi_details(uuid) to anon, authenticated;
