-- Local/dev seed: UAT personas around a center point in Hammarby sjöstad,
-- Stockholm, at the distances QA tests (0.8 / 4.9 / 5.0 / 5.2 km north of
-- Anna). Every persona signs in with password "grannlan-test-1".
-- Points: each gets the 10 starting points from verification.

with personas(id, email, name, km) as (values
  ('00000000-0000-4000-a000-000000000001'::uuid, 'anna@test.grannlan.se',    'Anna Andersson',  0.0),
  ('00000000-0000-4000-a000-000000000002'::uuid, 'bertil@test.grannlan.se',  'Bertil Berg',     0.8),
  ('00000000-0000-4000-a000-000000000003'::uuid, 'cecilia@test.grannlan.se', 'Cecilia Carlsson', 4.9),
  ('00000000-0000-4000-a000-000000000004'::uuid, 'david@test.grannlan.se',   'David Dahl',      5.0),
  ('00000000-0000-4000-a000-000000000005'::uuid, 'eva@test.grannlan.se',     'Eva Ek',          5.2)
)
insert into auth.users (instance_id, id, aud, role, email, encrypted_password,
                        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
                        confirmation_token, recovery_token, email_change_token_new, email_change,
                        created_at, updated_at)
select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email,
       extensions.crypt('grannlan-test-1', extensions.gen_salt('bf')),
       now(), '{"provider":"email","providers":["email"]}',
       jsonb_build_object('display_name', name), '', '', '', '', now(), now()
  from personas;

-- Home locations: due north of Anna. 1 km of latitude = 1/111.195 degrees.
insert into public.user_locations (user_id, lat, lng)
select id, 59.3050 + km / 111.19508, 18.0950
  from (values
    ('00000000-0000-4000-a000-000000000001'::uuid, 0.0),
    ('00000000-0000-4000-a000-000000000002'::uuid, 0.8),
    ('00000000-0000-4000-a000-000000000003'::uuid, 4.9),
    ('00000000-0000-4000-a000-000000000004'::uuid, 5.0),
    ('00000000-0000-4000-a000-000000000005'::uuid, 5.2)
  ) as t(id, km);

-- All personas are adults (18+ rule).
update public.profiles set birth_date = date '1985-06-15'
 where id::text like '00000000-0000-4000-a000-00000000000%';

insert into public.listings (id, owner_id, item_type, title, description, condition, photo_paths,
                             available_from, available_to, estimated_value_sek)
select l.id, l.owner, l.item_type, l.title, l.descr, l.cond::public.item_condition,
       array[l.owner::text || '/' || l.id::text || '/1.jpg'],
       public.today(), public.today() + 90, l.value
  from (values
    ('10000000-0000-4000-a000-000000000001'::uuid, '00000000-0000-4000-a000-000000000002'::uuid,
     'drill', 'Borrmaskin Bosch 18V', 'Två batterier och bitsats ingår.', 'good', 1800),
    ('10000000-0000-4000-a000-000000000002'::uuid, '00000000-0000-4000-a000-000000000002'::uuid,
     'step_ladder', 'Trappstege 5 steg', 'Lätt aluminiumstege.', 'used', 900),
    ('10000000-0000-4000-a000-000000000003'::uuid, '00000000-0000-4000-a000-000000000003'::uuid,
     'saw', 'Bågsåg', 'Nytt blad.', 'good', 250),
    ('10000000-0000-4000-a000-000000000004'::uuid, '00000000-0000-4000-a000-000000000004'::uuid,
     'folding_chair', 'Fällstolar (6 st)', 'Perfekt till kalaset.', 'used', 600),
    ('10000000-0000-4000-a000-000000000005'::uuid, '00000000-0000-4000-a000-000000000005'::uuid,
     'trailer', 'Släpvagn 750 kg', 'Kräver dragkrok.', 'good', 12000),
    ('10000000-0000-4000-a000-000000000006'::uuid, '00000000-0000-4000-a000-000000000001'::uuid,
     'waffle_iron', 'Våffeljärn', 'Hjärtformade våfflor.', 'new', 400)
  ) as l(id, owner, item_type, title, descr, cond, value);
