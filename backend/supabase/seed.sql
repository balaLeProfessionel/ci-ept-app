-- =============================================================================
-- CI-EPT — Données de démonstration pour le développement LOCAL uniquement.
-- Chargées automatiquement par « npm run db:start » (premier démarrage) et « npm run db:reset ».
-- Jamais envoyées en ligne : « supabase db push » n'applique que les migrations.
--
-- Comptes de test (mot de passe commun : CiEpt-local-2026) :
--   amir@ci-ept.test        Amir (administrateur global)
--   finance@ci-ept.test     président de la commission Finance
--   formation@ci-ept.test   présidente de la commission Formation
--   mosquee@ci-ept.test     président de la commission Mosquée (bibliothèque, tours d'adhan)
--   membre@ci-ept.test      membre simple (Abdou Ba)
--   membre2@ci-ept.test     membre simple (Aïcha Diop)
-- =============================================================================

-- 1. Comptes : le trigger creer_profil crée le profil à partir des métadonnées
with comptes (id, email, prenom, nom, genre, classe, telephone) as (
  values
    ('00000000-0000-4000-a000-000000000001'::uuid, 'amir@ci-ept.test',      'Moussa',  'Diallo', 'HOMME', 'DIC3 Génie civil',       '770000001'),
    ('00000000-0000-4000-a000-000000000002'::uuid, 'finance@ci-ept.test',   'Ibrahima','Sow',    'HOMME', 'DIC2 Génie électrique',  '770000002'),
    ('00000000-0000-4000-a000-000000000003'::uuid, 'formation@ci-ept.test', 'Mariama', 'Ndiaye', 'FEMME', 'DIC3 Informatique',      '770000003'),
    ('00000000-0000-4000-a000-000000000004'::uuid, 'mosquee@ci-ept.test',   'Ousmane', 'Fall',   'HOMME', 'DIC1 Génie mécanique',   '770000004'),
    ('00000000-0000-4000-a000-000000000005'::uuid, 'membre@ci-ept.test',    'Abdou',   'Ba',     'HOMME', 'DIC2 Informatique',      '770000005'),
    ('00000000-0000-4000-a000-000000000006'::uuid, 'membre2@ci-ept.test',   'Aïcha',   'Diop',   'FEMME', null,                     null)
),
utilisateurs as (
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, email_change, email_change_token_new, recovery_token
  )
  select
    '00000000-0000-0000-0000-000000000000', c.id, 'authenticated', 'authenticated', c.email,
    extensions.crypt('CiEpt-local-2026', extensions.gen_salt('bf')), now(),
    '{"provider": "email", "providers": ["email"]}'::jsonb,
    jsonb_strip_nulls(jsonb_build_object(
      'prenom', c.prenom, 'nom', c.nom, 'genre', c.genre, 'classe', c.classe, 'telephone', c.telephone
    )),
    now(), now(), '', '', '', ''
  from comptes c
  returning id, email
)
insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from utilisateurs u;

-- 2. Rôles, présidences et adhésions
update public.profil set role = 'AMIR' where email = 'amir@ci-ept.test';

update public.commission set president_id = '00000000-0000-4000-a000-000000000002' where code = 'FINANCE';
update public.commission set president_id = '00000000-0000-4000-a000-000000000003' where code = 'FORMATION';
update public.commission set president_id = '00000000-0000-4000-a000-000000000004' where code = 'MOSQUEE';

insert into public.adhesion (profil_id, commission_id)
select p.id, c.id
from (values
  ('00000000-0000-4000-a000-000000000002'::uuid, 'FINANCE'::public.code_commission),
  ('00000000-0000-4000-a000-000000000003', 'FORMATION'),
  ('00000000-0000-4000-a000-000000000004', 'MOSQUEE'),
  ('00000000-0000-4000-a000-000000000005', 'FORMATION'),
  ('00000000-0000-4000-a000-000000000006', 'FEMININE')
) as a (profil, code)
join public.profil p on p.id = a.profil
join public.commission c on c.code = a.code;

-- 3. Cours, séances, inscriptions et progression
insert into public.cours (id, commission_id, titre, description, categorie, formateur, date_debut, statut, reserve_a)
select x.id, c.id, x.titre, x.description, x.categorie::public.categorie_cours, x.formateur, x.debut, x.statut::public.statut_cours, x.reserve::public.genre
from (values
  ('00000000-0000-4000-b000-000000000001'::uuid, 'Coran · Règles de Tajweed', 'Apprentissage du Coran avec les règles de Tajweed.', 'TAJWID', 'Oustaz Mouhammad Kane', date '2026-10-04', 'EN_COURS', null),
  ('00000000-0000-4000-b000-000000000002', 'Al Akhdari', 'Jurisprudence de la prière selon le rite malikite.', 'FIQH', 'Oustaz Cheikh Sarr', date '2026-09-06', 'TERMINE', null),
  ('00000000-0000-4000-b000-000000000003', '40 Hadiths', 'Les quarante hadiths de l''imam Nawawi.', 'HADITH', 'Oustaz Cheikh Sarr', date '2026-11-08', 'EN_COURS', null),
  ('00000000-0000-4000-b000-000000000004', 'Ar-Risala', 'L''épître d''Ibn Abi Zayd al-Qayrawani.', 'FIQH', 'Oustaz Mouhammad Kane', date '2027-01-10', 'A_VENIR', null),
  ('00000000-0000-4000-b000-000000000005', 'Tajweed pour les sœurs', 'Cours réservé aux étudiantes.', 'TAJWID', 'Oustaza Fatou Gueye', date '2026-10-11', 'EN_COURS', 'FEMME')
) as x (id, titre, description, categorie, formateur, debut, statut, reserve)
cross join lateral (select id from public.commission where code = 'FORMATION') c;

-- 12 séances hebdomadaires pour le cours de Coran : les 6 premières sont terminées
-- un quiz toutes les deux séances (5 quiz au total)
insert into public.seance (cours_id, titre, date, statut, enregistrement_url, quiz_url)
select '00000000-0000-4000-b000-000000000001',
       'Séance ' || n,
       timestamptz '2026-10-04 10:00+00' + (n - 1) * interval '7 days',
       case when n <= 6 then 'TERMINEE' else 'PREVUE' end::public.statut_seance,
       case when n <= 6 then 'https://exemple.invalid/audio/coran-seance-' || n || '.mp3' end,
       case when n % 2 = 0 and n <= 10 then 'https://exemple.invalid/quiz/coran-' || n end
from generate_series(1, 12) as n;

insert into public.inscription_cours (profil_id, cours_id) values
  ('00000000-0000-4000-a000-000000000005', '00000000-0000-4000-b000-000000000001'),
  ('00000000-0000-4000-a000-000000000005', '00000000-0000-4000-b000-000000000002'),
  ('00000000-0000-4000-a000-000000000006', '00000000-0000-4000-b000-000000000005');

-- Abdou a écouté les 6 séances terminées et réussi les quiz des séances 2 et 4
insert into public.suivi_seance (profil_id, seance_id, ecoutee_le, quiz_reussi)
select '00000000-0000-4000-a000-000000000005', s.id, s.date + interval '2 days',
       s.titre in ('Séance 2', 'Séance 4')
from public.seance s
where s.cours_id = '00000000-0000-4000-b000-000000000001' and s.statut = 'TERMINEE';

insert into public.annonce_cours (cours_id, auteur_id, message, type) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000003',
   'La séance 7 commence à 10 h 30 exceptionnellement.', 'RAPPEL');

-- 4. Événements
insert into public.evenement (commission_id, titre, categorie, date_debut, date_fin, lieu, theme)
select c.id, x.titre, x.categorie::public.categorie_evenement, x.debut, x.fin, x.lieu, x.theme
from (values
  ('FORMATION'::public.code_commission, 'Conférence : la jeunesse et la foi', 'CONFERENCE', timestamptz '2026-12-12 17:00+00', timestamptz '2026-12-12 19:00+00', 'Amphi A', 'La jeunesse et la foi'),
  ('MOSQUEE', 'Set-setal de la mosquée', 'SOCIAL', timestamptz '2026-12-13 09:00+00', timestamptz '2026-12-13 12:00+00', 'Mosquée de l''EPT', null)
) as x (code, titre, categorie, debut, fin, lieu, theme)
join public.commission c on c.code = x.code;

-- 5. Bibliothèque
insert into public.livre (id, titre, auteur, categorie, stock_total) values
  ('00000000-0000-4000-c000-000000000001', 'Riyad as-Salihin', 'An-Nawawi', 'HADITH', 2),
  ('00000000-0000-4000-c000-000000000002', 'Les 40 hadiths', 'An-Nawawi', 'HADITH', 3),
  ('00000000-0000-4000-c000-000000000003', 'Matn Al Akhdari', 'Abd ar-Rahman al-Akhdari', 'FIQH', 2),
  ('00000000-0000-4000-c000-000000000004', 'Tafsir Ibn Kathir · tome 1', 'Ibn Kathir', 'CORAN_TAFSIR', 1),
  ('00000000-0000-4000-c000-000000000005', 'Ar-Raheeq al-Makhtum', 'Al-Mubarakpuri', 'SIRA_HISTOIRE', 1);

insert into public.emprunt (livre_id, profil_id, statut, date_emprunt, date_retour_prevue, valide_par) values
  ('00000000-0000-4000-c000-000000000001', '00000000-0000-4000-a000-000000000005', 'EN_COURS',
   date '2026-12-01', date '2027-01-01', '00000000-0000-4000-a000-000000000004'),
  ('00000000-0000-4000-c000-000000000004', '00000000-0000-4000-a000-000000000006', 'EN_COURS',
   date '2026-11-20', date '2026-12-20', '00000000-0000-4000-a000-000000000004');
insert into public.emprunt (livre_id, profil_id) values
  ('00000000-0000-4000-c000-000000000005', '00000000-0000-4000-a000-000000000005');

-- 6. Boutique : produits, une commande payée et prête au retrait
insert into public.produit (id, nom, description, categorie, prix, stock) values
  ('00000000-0000-4000-d000-000000000001', 'Dattes · 1 paquet', 'Paquet de 500 g.', 'CONSOMMABLE', 500, 40),
  ('00000000-0000-4000-d000-000000000002', 'Siwak', 'Bâton de siwak naturel.', 'CONSOMMABLE', 100, 100),
  ('00000000-0000-4000-d000-000000000003', 'Musc Tahara', 'Flacon de 6 ml.', 'CONSOMMABLE', 2250, 15),
  ('00000000-0000-4000-d000-000000000004', 'Jallaba longue manche', 'Tailles S à XL.', 'VETEMENT', 4500, 12),
  ('00000000-0000-4000-d000-000000000005', 'Abaya verte', 'Tailles S à L.', 'VETEMENT', 4000, 8),
  ('00000000-0000-4000-d000-000000000006', 'Support de Coran', 'Support pliable en bois.', 'ACCESSOIRE', 1000, 20);

insert into public.commande (id, profil_id) values
  ('00000000-0000-4000-e000-000000000001', '00000000-0000-4000-a000-000000000005');
insert into public.ligne_commande (commande_id, produit_id, quantite) values
  ('00000000-0000-4000-e000-000000000001', '00000000-0000-4000-d000-000000000005', 1),
  ('00000000-0000-4000-e000-000000000001', '00000000-0000-4000-d000-000000000002', 5);
insert into public.paiement (profil_id, commande_id, type, montant, moyen, reference_transaction, statut, valide_par) values
  ('00000000-0000-4000-a000-000000000005', '00000000-0000-4000-e000-000000000001', 'COMMANDE', 4500, 'WAVE',
   'DEMO-WAVE-0001', 'CONFIRME', '00000000-0000-4000-a000-000000000002');
update public.commande set statut = 'PRETE' where id = '00000000-0000-4000-e000-000000000001';
update public.produit set stock = stock - 1 where id = '00000000-0000-4000-d000-000000000005';
update public.produit set stock = stock - 5 where id = '00000000-0000-4000-d000-000000000002';

-- 7. Cotisation confirmée de novembre (facultative) et un don en attente
insert into public.paiement (profil_id, type, montant, moyen, reference_transaction, statut, mois, annee, valide_par) values
  ('00000000-0000-4000-a000-000000000005', 'COTISATION', 1000, 'ORANGE_MONEY', 'DEMO-OM-0001', 'CONFIRME', 11, 2026,
   '00000000-0000-4000-a000-000000000002');
insert into public.paiement (profil_id, type, montant, moyen, reference_transaction) values
  ('00000000-0000-4000-a000-000000000006', 'DON', 2000, 'WAVE', 'DEMO-WAVE-0002');

-- 8. Tours d'adhan
insert into public.tache (id, nom, type, responsable_id) values
  ('00000000-0000-4000-f000-000000000001', 'Adhan', 'ADHAN', '00000000-0000-4000-a000-000000000004');
insert into public.affectation (tache_id, profil_id, jour, priere) values
  ('00000000-0000-4000-f000-000000000001', '00000000-0000-4000-a000-000000000005', 'SAMEDI', 'FAJR'),
  ('00000000-0000-4000-f000-000000000001', '00000000-0000-4000-a000-000000000004', 'SAMEDI', 'MAGHRIB');

-- 9. Archives : un dossier, un article, des médias
insert into public.dossier (id, titre, description, cree_par) values
  ('00000000-0000-4000-9000-000000000001', 'Ramadan 2026', 'Photos, articles et médias du Ramadan 2026.', '00000000-0000-4000-a000-000000000001');

insert into public.publication (auteur_id, titre, contenu, dossier_id) values
  ('00000000-0000-4000-a000-000000000001', 'Historique du comité islamique de l''EPT',
   'Le Comité islamique de l''École polytechnique de Thiès réunit les étudiants autour du Coran, de la Sounnah et de l''entraide.', null),
  ('00000000-0000-4000-a000-000000000001', 'Bilan de la collecte du Ramadan',
   'Merci à tous les donateurs : 120 kits alimentaires ont été distribués.', '00000000-0000-4000-9000-000000000001');

insert into public.contenu_mediatheque (ajoute_par, titre, type, categorie, dossier_id, auteur, lien) values
  ('00000000-0000-4000-a000-000000000001', 'Taraweeh du 12 mars', 'AUDIO', 'RECITATION',
   '00000000-0000-4000-9000-000000000001', 'Imam Mahamadou Sabiou', 'https://exemple.invalid/audio/taraweeh-12-mars.mp3'),
  ('00000000-0000-4000-a000-000000000001', 'Les enseignements à tirer de la sourate Al-Hujurat', 'VIDEO', 'CONFERENCE',
   null, 'Oustaz Mouhammad Kane', 'https://exemple.invalid/video/al-hujurat');
