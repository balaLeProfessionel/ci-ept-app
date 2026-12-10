-- Cours réservés à un genre, contenus réservés aux inscrits, progression
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

insert into auth.users (id, email, raw_user_meta_data) values
  ('22222222-2222-2222-2222-222222222222', 'soeur@test.sn', '{"prenom":"Fatou","nom":"Test","genre":"FEMME"}'),
  ('33333333-3333-3333-3333-333333333333', 'frere@test.sn', '{"prenom":"Moussa","nom":"Test","genre":"HOMME"}');

insert into public.cours (id, commission_id, titre, categorie, reserve_a)
select 'c0000000-0000-0000-0000-00000000000f'::uuid, id, 'Tajwid sœurs', 'TAJWID', 'FEMME' from public.commission where code = 'FORMATION';
insert into public.cours (id, commission_id, titre, categorie)
select 'c0000000-0000-0000-0000-00000000000a'::uuid, id, 'Fiqh', 'FIQH' from public.commission where code = 'FORMATION';
insert into public.seance (id, cours_id, titre, date, quiz_url) values
  ('5e000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-00000000000a', 'Séance 1', now(), 'https://quiz/1'),
  ('5e000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-00000000000a', 'Séance 2', now(), null);
insert into public.support_cours (cours_id, titre, fichier)
values ('c0000000-0000-0000-0000-00000000000a', 'Résumé', 'c0000000-0000-0000-0000-00000000000a/resume.pdf');

set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select is((select count(*)::int from public.cours where id in ('c0000000-0000-0000-0000-00000000000f', 'c0000000-0000-0000-0000-00000000000a')), 1, 'un frère ne voit pas le cours réservé aux sœurs');
select throws_ok(
  $$insert into public.inscription_cours (profil_id, cours_id) values ('33333333-3333-3333-3333-333333333333', 'c0000000-0000-0000-0000-00000000000f')$$,
  'P0001', 'Ce cours est réservé aux femmes uniquement.', 'un frère ne peut pas s''inscrire au cours des sœurs');
select is((select count(*)::int from public.seance), 0, 'un non-inscrit ne voit pas les séances');
select is((select count(*)::int from public.support_cours), 0, 'un non-inscrit ne voit pas les supports');
select lives_ok(
  $$insert into public.inscription_cours (profil_id, cours_id) values ('33333333-3333-3333-3333-333333333333', 'c0000000-0000-0000-0000-00000000000a')$$,
  'un membre s''inscrit à un cours mixte');
select is((select count(*)::int from public.seance), 2, 'un inscrit voit les séances');
select is((select count(*)::int from public.support_cours), 1, 'un inscrit voit les supports');
select lives_ok(
  $$insert into public.suivi_seance (profil_id, seance_id, ecoutee_le, quiz_reussi) values ('33333333-3333-3333-3333-333333333333', '5e000000-0000-0000-0000-000000000001', now(), true)$$,
  'un inscrit coche sa séance écoutée et son quiz réussi');
select results_eq(
  $$select nb_seances, nb_ecoutees, nb_quiz, nb_quiz_reussis from public.v_progression_cours$$,
  $$values (2, 1, 1, 1)$$,
  'la progression est calculée : 1 séance écoutée sur 2, 1 quiz réussi sur 1');
select throws_ok(
  $$insert into public.suivi_seance (profil_id, seance_id, ecoutee_le) values ('22222222-2222-2222-2222-222222222222', '5e000000-0000-0000-0000-000000000002', now())$$,
  '42501', null, 'on ne peut pas cocher pour un autre membre');

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
select throws_ok(
  $$insert into public.suivi_seance (profil_id, seance_id, ecoutee_le) values ('22222222-2222-2222-2222-222222222222', '5e000000-0000-0000-0000-000000000002', now())$$,
  '42501', null, 'on ne coche pas une séance d''un cours où l''on n''est pas inscrit');
reset role;

select * from finish();
rollback;
