-- Cotisations, commandes, stock et retrait au local
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

insert into auth.users (id, email, raw_user_meta_data) values
  ('22222222-2222-2222-2222-222222222222', 'finance@test.sn', '{"prenom":"Fatou","nom":"Finance","genre":"FEMME"}'),
  ('33333333-3333-3333-3333-333333333333', 'membre@test.sn',  '{"prenom":"Moussa","nom":"Membre","genre":"HOMME"}');
update public.commission set president_id = '22222222-2222-2222-2222-222222222222' where code = 'FINANCE';
insert into public.produit (id, nom, categorie, prix, stock)
values ('d0000000-0000-0000-0000-000000000001', 'T-shirt', 'VETEMENT', 2500.50, 1);

-- Cotisation
set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select throws_ok(
  $$insert into public.paiement (profil_id, type, montant, moyen, reference_transaction, mois, annee) values ('33333333-3333-3333-3333-333333333333', 'COTISATION', 500, 'WAVE', 'R1', 12, 2026)$$,
  'P0001', 'Le montant de la cotisation doit être de 1000.00 FCFA.', 'une cotisation doit valoir le montant du paramètre');
insert into public.paiement (profil_id, type, montant, moyen, reference_transaction, mois, annee, statut)
values ('33333333-3333-3333-3333-333333333333', 'COTISATION', 1000, 'WAVE', 'R2', 12, 2026, 'CONFIRME');
select is((select statut::text from public.paiement where reference_transaction = 'R2'), 'EN_ATTENTE', 'un paiement déclaré démarre toujours en attente');
select throws_ok(
  $$select public.confirmer_paiement(id) from public.paiement where reference_transaction = 'R2'$$,
  'P0001', 'Action réservée au président de la commission Finance.', 'un membre ne confirme pas son propre paiement');
insert into public.paiement (profil_id, type, montant, moyen, reference_transaction, mois, annee)
values ('33333333-3333-3333-3333-333333333333', 'COTISATION', 1000, 'WAVE', 'R3', 12, 2026);

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
select lives_ok($$select public.confirmer_paiement(id) from public.paiement where reference_transaction = 'R2'$$, 'la Finance confirme une cotisation');
select throws_ok(
  $$select public.confirmer_paiement(id) from public.paiement where reference_transaction = 'R3'$$,
  'P0001', 'Une cotisation est déjà confirmée pour ce membre et ce mois.', 'pas deux cotisations confirmées pour le même mois');

-- Commandes : deux commandes pour un seul article en stock
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select isnt(public.passer_commande('[{"produit_id":"d0000000-0000-0000-0000-000000000001","quantite":1}]'), null, 'un membre passe une commande depuis son panier');
select throws_ok(
  $$insert into public.paiement (profil_id, commande_id, type, montant, moyen, reference_transaction) select '33333333-3333-3333-3333-333333333333', c.id, 'COMMANDE', 100, 'WAVE', 'X' from public.commande c$$,
  'P0001', 'Le montant doit être égal au total de la commande (2500.50 FCFA).', 'le paiement doit égaler le total de la commande');
insert into public.paiement (profil_id, commande_id, type, montant, moyen, reference_transaction)
select '33333333-3333-3333-3333-333333333333', c.id, 'COMMANDE', 2500.50, 'WAVE', 'C1' from public.commande c;
select public.passer_commande('[{"produit_id":"d0000000-0000-0000-0000-000000000001","quantite":1}]');
insert into public.paiement (profil_id, commande_id, type, montant, moyen, reference_transaction)
select '33333333-3333-3333-3333-333333333333', c.id, 'COMMANDE', 2500.50, 'ORANGE_MONEY', 'C2'
from public.commande c where not exists (select 1 from public.paiement p where p.commande_id = c.id);
select throws_ok(
  $$select public.marquer_commande_prete(commande_id) from public.paiement where reference_transaction = 'C1'$$,
  'P0001', 'Action réservée au président de la commission Finance.', 'un membre ne marque pas sa commande prête');

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
select throws_ok(
  $$select public.marquer_commande_prete(commande_id) from public.paiement where reference_transaction = 'C1'$$,
  'P0001', 'Seule une commande payée (validée) peut être marquée prête.', 'une commande non payée ne peut pas être prête');
select lives_ok($$select public.confirmer_paiement(id) from public.paiement where reference_transaction = 'C1'$$, 'la Finance confirme la première commande');
select throws_ok(
  $$select public.confirmer_paiement(id) from public.paiement where reference_transaction = 'C2'$$,
  'P0001', 'Stock insuffisant pour « T-shirt » (0 en stock, 1 demandé(s)).', 'la seconde commande est refusée faute de stock');
select is((select stock from public.produit where id = 'd0000000-0000-0000-0000-000000000001'), 0, 'le stock est décrémenté à la confirmation');
select throws_ok(
  $$select public.marquer_commande_retiree(commande_id) from public.paiement where reference_transaction = 'C1'$$,
  'P0001', 'Seule une commande prête peut être marquée retirée.', 'une commande doit être prête avant d''être retirée');
select lives_ok($$select public.marquer_commande_prete(commande_id) from public.paiement where reference_transaction = 'C1'$$, 'la commande payée est marquée prête');
select lives_ok($$select public.marquer_commande_retiree(commande_id) from public.paiement where reference_transaction = 'C1'$$, 'la commande prête est marquée retirée');
reset role;

-- Paramètre absent : le contrôle ne doit pas sauter
delete from public.parametre where cle = 'MONTANT_COTISATION';
set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
select throws_ok(
  $$insert into public.paiement (profil_id, type, montant, moyen, reference_transaction, mois, annee) values ('33333333-3333-3333-3333-333333333333', 'COTISATION', 1000, 'WAVE', 'R4', 11, 2026)$$,
  'P0001', 'Paramètre MONTANT_COTISATION manquant.', 'sans paramètre de montant, la cotisation est refusée');
reset role;

select * from finish();
rollback;
