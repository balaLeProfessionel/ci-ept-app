-- Paramètres gérés par commission, archives, espaces de stockage, visiteur non connecté
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email, raw_user_meta_data) values
  ('11111111-1111-1111-1111-111111111111', 'amir@test.sn',    '{"prenom":"Amir","nom":"Test","genre":"HOMME"}'),
  ('22222222-2222-2222-2222-222222222222', 'finance@test.sn', '{"prenom":"Fatou","nom":"Finance","genre":"FEMME"}'),
  ('33333333-3333-3333-3333-333333333333', 'membre@test.sn',  '{"prenom":"Moussa","nom":"Membre","genre":"HOMME"}'),
  ('44444444-4444-4444-4444-444444444444', 'mosquee@test.sn', '{"prenom":"Ibou","nom":"Mosquée","genre":"HOMME"}');
update public.profil set role = 'AMIR' where id = '11111111-1111-1111-1111-111111111111';
update public.commission set president_id = '22222222-2222-2222-2222-222222222222' where code = 'FINANCE';
update public.commission set president_id = '44444444-4444-4444-4444-444444444444' where code = 'MOSQUEE';
insert into public.cours (id, commission_id, titre, categorie)
select 'c0000000-0000-0000-0000-00000000000a'::uuid, id, 'Fiqh', 'FIQH' from public.commission where code = 'FORMATION';
insert into storage.objects (bucket_id, name)
values ('supports-cours', 'c0000000-0000-0000-0000-00000000000a/resume.pdf');

-- Affiche des horaires de prière : gérée par la Mosquée uniquement
set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
update public.parametre set valeur = 'membre.png' where cle = 'HORAIRES_PRIERE_IMAGE';
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
update public.parametre set valeur = 'finance.png' where cle = 'HORAIRES_PRIERE_IMAGE';
select is((select valeur from public.parametre where cle = 'HORAIRES_PRIERE_IMAGE'), '', 'ni un membre ni la Finance ne modifient l''affiche');
set local request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
update public.parametre set valeur = 'horaires/affiche.png' where cle = 'HORAIRES_PRIERE_IMAGE';
update public.parametre set valeur = '1' where cle = 'MONTANT_COTISATION';
select is((select valeur from public.parametre where cle = 'HORAIRES_PRIERE_IMAGE'), 'horaires/affiche.png', 'la Mosquée modifie l''affiche');
select is((select valeur from public.parametre where cle = 'MONTANT_COTISATION'), '1000.00', 'la Mosquée ne modifie pas le montant de la cotisation');

-- Archives
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
select lives_ok(
  $$insert into public.dossier (titre, cree_par) values ('Ramadan 2026', '11111111-1111-1111-1111-111111111111')$$,
  'un administrateur crée un dossier d''archives');
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select throws_ok(
  $$insert into public.photo (dossier_id, image, ajoute_par) select id, 'p.jpg', '33333333-3333-3333-3333-333333333333' from public.dossier$$,
  '42501', null, 'un membre n''ajoute pas de photo');

-- Stockage
select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('images', 'x.png')$$,
  '42501', null, 'un membre ne dépose pas d''image');
select is((select count(*)::int from storage.objects where bucket_id = 'supports-cours'), 0, 'un non-inscrit ne voit pas les PDF du cours');
insert into public.inscription_cours (profil_id, cours_id) values ('33333333-3333-3333-3333-333333333333', 'c0000000-0000-0000-0000-00000000000a');
select is((select count(*)::int from storage.objects where bucket_id = 'supports-cours'), 1, 'un inscrit voit les PDF du cours');
reset role;

-- Visiteur non connecté
set local role anon;
select is((select count(*)::int from public.commission), 0, 'un visiteur non connecté ne voit aucune donnée');
reset role;

select * from finish();
rollback;
