-- Emprunts : demande, validation par le président Mosquée, renouvellement, retour
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email, raw_user_meta_data) values
  ('22222222-2222-2222-2222-222222222222', 'soeur@test.sn',   '{"prenom":"Fatou","nom":"Test","genre":"FEMME"}'),
  ('33333333-3333-3333-3333-333333333333', 'frere@test.sn',   '{"prenom":"Moussa","nom":"Test","genre":"HOMME"}'),
  ('44444444-4444-4444-4444-444444444444', 'mosquee@test.sn', '{"prenom":"Ibou","nom":"Mosquée","genre":"HOMME"}');
update public.commission set president_id = '44444444-4444-4444-4444-444444444444' where code = 'MOSQUEE';
insert into public.livre (id, titre, categorie, stock_total)
values ('b0000000-0000-0000-0000-000000000001', 'Riyad as-Salihin', 'HADITH', 1);

set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select lives_ok(
  $$insert into public.emprunt (livre_id, profil_id) values ('b0000000-0000-0000-0000-000000000001', '33333333-3333-3333-3333-333333333333')$$,
  'un membre demande un emprunt');
select throws_ok(
  $$select public.valider_emprunt(id) from public.emprunt$$,
  'P0001', 'Action réservée au gérant de la bibliothèque.', 'un membre ne valide pas sa propre demande');
update public.emprunt set statut = 'EN_COURS';
select is((select statut::text from public.emprunt), 'DEMANDE', 'un membre ne peut pas modifier sa demande directement');

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
insert into public.emprunt (livre_id, profil_id) values ('b0000000-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222');
select is((select count(*)::int from public.emprunt), 1, 'un membre ne voit que ses emprunts');

set local request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
select lives_ok(
  $$select public.valider_emprunt(id) from public.emprunt where profil_id = '33333333-3333-3333-3333-333333333333'$$,
  'le président Mosquée valide un emprunt');
select throws_ok(
  $$select public.valider_emprunt(id) from public.emprunt where profil_id = '22222222-2222-2222-2222-222222222222'$$,
  'P0001', 'Aucun exemplaire de ce livre n''est disponible.', 'pas de validation sans exemplaire disponible');

set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select public.renouveler_emprunt(id) from public.emprunt;
select is(
  (select date_retour_prevue from public.emprunt),
  ((current_date + interval '1 month') + interval '1 month')::date,
  'le renouvellement ajoute un mois');

set local request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
select is((select nb_disponibles from public.v_livre_disponibilite where id = 'b0000000-0000-0000-0000-000000000001'), 0, 'le livre emprunté n''est plus disponible');
select public.enregistrer_retour(id) from public.emprunt where profil_id = '33333333-3333-3333-3333-333333333333';
select is((select nb_disponibles from public.v_livre_disponibilite where id = 'b0000000-0000-0000-0000-000000000001'), 1, 'le livre rendu redevient disponible');
reset role;

select * from finish();
rollback;
