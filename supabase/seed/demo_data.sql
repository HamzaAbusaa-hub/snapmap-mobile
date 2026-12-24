-- Snapmap: demo data for testing and the class demonstration.
-- Adds sample POIs in Amman and Irbid. Run after 0001_initial_schema.sql.
-- These POIs have no owner (created_by is NULL), like POIs of deleted accounts.

insert into public.pois (name, description, category_id, location)
select v.name, v.description, c.id,
       extensions.st_setsrid(extensions.st_makepoint(v.lng, v.lat), 4326)::extensions.geography
from (values
  ('Amman Citadel', 'Hilltop ruins with a wide view over downtown Amman.', 'Architecture', 31.9539, 35.9349),
  ('Roman Theatre', 'Second-century theatre in the heart of downtown.', 'Architecture', 31.9517, 35.9393),
  ('Rainbow Street', 'Colourful street with cafes, shops and old houses.', 'Urban', 31.9497, 35.9230),
  ('King Abdullah I Mosque', 'Blue-domed mosque, beautiful in the late afternoon.', 'Architecture', 31.9622, 35.9137),
  ('Wild Jordan Center', 'Terrace with one of the best sunset views of the Citadel.', 'Sunset', 31.9516, 35.9294),
  ('Downtown Food Street', 'Busy street with falafel, hummus and sweets.', 'Food', 31.9525, 35.9340),
  ('Abdali Boulevard', 'Modern pedestrian boulevard with towers and lights.', 'Urban', 31.9640, 35.9100),
  ('JUST Campus', 'Jordan University of Science and Technology campus.', 'Architecture', 32.4950, 35.9912),
  ('Umm Qais', 'Ancient Gadara with a sunset view over the Jordan Valley.', 'Sunset', 32.6553, 35.6800),
  ('Ajloun Forest Reserve', 'Oak and pine forest with hiking trails.', 'Nature', 32.3700, 35.7100)
) as v(name, description, category, lat, lng)
join public.categories c on c.name = v.category;
