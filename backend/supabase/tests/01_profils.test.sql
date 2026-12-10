-- Inscription, protection du profil et confidentialité des coordonnées
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, email, raw_user_meta_data) values
  ('11111111-1111-1111-1111-111111111111', 'amir@test.sn',   '{"prenom":"Amir","nom":"Test","genre":"HOMME"}'),
  ('33333333-3333-3333-3333-333333333333', 'membre@test.sn', '{"prenom":"Moussa","nom":"Test","genre":"HOMME","classe":"DIC1"}');
update public.profil set role = 'AMIR' where id = '11111111-1111-1111-1111-111111111111';

select is((select count(*)::int from public.profil where id in ('11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333')), 2, 'un profil est créé à chaque inscription');
select is((select classe from public.profil where id = '33333333-3333-3333-3333-333333333333'), 'DIC1', 'la classe est enregistrée');
select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data) values (gen_random_uuid(), 'a@test.sn', '{"prenom":"A","nom":"B"}')$$,
  'P0001', 'Le genre est obligatoire (HOMME ou FEMME).', 'inscription refusée sans genre');
select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data) values (gen_random_uuid(), 'b@test.sn', '{"prenom":"A","nom":"B","genre":"homme"}')$$,
  'P0001', 'Le genre est obligatoire (HOMME ou FEMME).', 'inscription refusée avec un genre mal écrit');
select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data) values (gen_random_uuid(), 'c@test.sn', '{"prenom":"A","genre":"HOMME"}')$$,
  'P0001', 'Le prénom et le nom sont obligatoires.', 'inscription refusée sans nom');

set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select throws_ok(
  $$update public.profil set role = 'AMIR' where id = '33333333-3333-3333-3333-333333333333'$$,
  'P0001', 'Seul l''Amir ou le Secrétaire général peut modifier un rôle.', 'un membre ne peut pas changer son rôle');
select is((select count(*)::int from public.profil), 1, 'un membre ne voit que son propre profil complet');
select is((select count(*)::int from public.v_profil_public where id in ('11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333')), 2, 'un membre voit le prénom et le nom de tous');
reset role;

select * from finish();
rollback;
