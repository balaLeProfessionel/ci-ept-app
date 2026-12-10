-- =============================================================================
-- CI-EPT — Migration 1/5 : schéma (types, tables, contraintes, index, vues)
-- Référence : docs/modele-relationnel.md
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Types énumérés
-- -----------------------------------------------------------------------------
create type public.role as enum ('AMIR', 'SECRETAIRE_GENERAL', 'MEMBRE');
create type public.genre as enum ('HOMME', 'FEMME');
create type public.code_commission as enum (
  'MOSQUEE', 'FORMATION', 'FINANCE', 'SOCIALE', 'RELATIONS_EXT', 'AUDIOVISUEL', 'FEMININE'
);
create type public.statut_cours as enum ('A_VENIR', 'EN_COURS', 'TERMINE', 'ANNULE');
create type public.statut_seance as enum ('PREVUE', 'REPORTEE', 'ANNULEE', 'TERMINEE');
create type public.type_annonce as enum ('INFO', 'RAPPEL', 'REPORT', 'ANNULATION');
create type public.statut_emprunt as enum ('DEMANDE', 'EN_COURS', 'RENDU', 'REFUSE');
create type public.type_media as enum ('LIVRE_NUMERIQUE', 'AUDIO', 'VIDEO', 'DOCUMENT');
create type public.categorie_media as enum ('CONFERENCE', 'BAYAAN', 'KHOUTBA', 'RECITATION', 'AUTRE');
-- EN_ATTENTE → VALIDEE (paiement confirmé) → PRETE (au local) → RETIREE ; ANNULEE
create type public.statut_commande as enum ('EN_ATTENTE', 'VALIDEE', 'PRETE', 'RETIREE', 'ANNULEE');
create type public.type_paiement as enum ('COTISATION', 'DON', 'COMMANDE');
create type public.moyen_paiement as enum ('WAVE', 'ORANGE_MONEY');
create type public.statut_paiement as enum ('EN_ATTENTE', 'CONFIRME', 'REJETE');
create type public.type_tache as enum ('ADHAN', 'IMAMAT', 'RAMADAN');
create type public.jour as enum ('LUNDI', 'MARDI', 'MERCREDI', 'JEUDI', 'VENDREDI', 'SAMEDI', 'DIMANCHE');
create type public.priere as enum ('FAJR', 'DHUHR', 'ASR', 'MAGHRIB', 'ISHA', 'JUMUA');
create type public.categorie_cours as enum (
  'TAJWID', 'TAFSIR', 'FIQH', 'AQIDA', 'HADITH', 'SIRA', 'LANGUE_ARABE', 'AUTRE'
);
create type public.categorie_evenement as enum (
  'CONFERENCE', 'SEMINAIRE', 'RAMADAN', 'SORTIE', 'SOCIAL', 'AUTRE'
);
create type public.categorie_livre as enum (
  'CORAN_TAFSIR', 'HADITH', 'FIQH', 'AQIDA', 'SIRA_HISTOIRE', 'SPIRITUALITE', 'LANGUE_ARABE', 'AUTRE'
);
create type public.categorie_produit as enum ('VETEMENT', 'CONSOMMABLE', 'ACCESSOIRE', 'EVENEMENT', 'AUTRE');

-- -----------------------------------------------------------------------------
-- 2. Utilisateurs et commissions
-- -----------------------------------------------------------------------------
create table public.profil (
  id               uuid primary key references auth.users (id) on delete cascade,
  prenom           text not null,
  nom              text not null,
  email            text not null unique,
  telephone        text,
  genre            public.genre not null,
  classe           text,                    -- facultatif, ex. « DIC1 Génie informatique »
  role             public.role not null default 'MEMBRE',
  date_inscription timestamptz not null default now(),
  created_at       timestamptz not null default now()
);

create table public.commission (
  id           uuid primary key default gen_random_uuid(),
  code         public.code_commission not null unique,
  nom          text not null,
  description  text,
  president_id uuid references public.profil (id) on delete set null,
  created_at   timestamptz not null default now()
);

create table public.adhesion (
  profil_id     uuid not null references public.profil (id) on delete cascade,
  commission_id uuid not null references public.commission (id) on delete cascade,
  date_adhesion date not null default current_date,
  created_at    timestamptz not null default now(),
  primary key (profil_id, commission_id)
);

-- -----------------------------------------------------------------------------
-- 3. Cours
-- -----------------------------------------------------------------------------
create table public.cours (
  id            uuid primary key default gen_random_uuid(),
  commission_id uuid not null references public.commission (id),
  titre         text not null,
  description   text,
  categorie     public.categorie_cours not null,
  formateur     text,
  date_debut    date,
  statut        public.statut_cours not null default 'A_VENIR',
  reserve_a     public.genre,            -- vide = cours mixte
  lien_whatsapp text,
  created_at    timestamptz not null default now()
);

create table public.seance (
  id                 uuid primary key default gen_random_uuid(),
  cours_id           uuid not null references public.cours (id) on delete cascade,
  titre              text not null,
  date               timestamptz not null,
  statut             public.statut_seance not null default 'PREVUE',
  enregistrement_url text,
  quiz_url           text,
  created_at         timestamptz not null default now()
);

create table public.inscription_cours (
  profil_id        uuid not null references public.profil (id) on delete cascade,
  cours_id         uuid not null references public.cours (id) on delete cascade,
  date_inscription timestamptz not null default now(),
  created_at       timestamptz not null default now(),
  primary key (profil_id, cours_id)
);

create table public.annonce_cours (
  id               uuid primary key default gen_random_uuid(),
  cours_id         uuid not null references public.cours (id) on delete cascade,
  auteur_id        uuid not null references public.profil (id),
  message          text not null,
  type             public.type_annonce not null default 'INFO',
  date_publication timestamptz not null default now(),
  created_at       timestamptz not null default now()
);

-- Supports de cours (PDF…) ; le fichier est dans l'espace de stockage « supports-cours »
create table public.support_cours (
  id          uuid primary key default gen_random_uuid(),
  cours_id    uuid not null references public.cours (id) on delete cascade,
  titre       text not null,
  description text,
  fichier     text not null,              -- chemin dans le stockage : <cours_id>/<nom du fichier>
  taille_ko   integer check (taille_ko >= 0),
  created_at  timestamptz not null default now()
);

-- Progression : le membre coche lui-même « écoutée » et « quiz réussi » (quiz = lien externe)
create table public.suivi_seance (
  profil_id   uuid not null references public.profil (id) on delete cascade,
  seance_id   uuid not null references public.seance (id) on delete cascade,
  ecoutee_le  timestamptz,
  quiz_reussi boolean not null default false,
  created_at  timestamptz not null default now(),
  primary key (profil_id, seance_id)
);

-- -----------------------------------------------------------------------------
-- 4. Événements
-- -----------------------------------------------------------------------------
create table public.evenement (
  id            uuid primary key default gen_random_uuid(),
  commission_id uuid not null references public.commission (id),
  titre         text not null,
  categorie     public.categorie_evenement not null,
  date_debut    timestamptz not null,
  date_fin      timestamptz not null,
  lieu          text,
  theme         text,
  description   text,
  created_at    timestamptz not null default now(),
  constraint evenement_dates_ck check (date_fin >= date_debut)
);

create table public.participation (
  profil_id        uuid not null references public.profil (id) on delete cascade,
  evenement_id     uuid not null references public.evenement (id) on delete cascade,
  date_inscription timestamptz not null default now(),
  created_at       timestamptz not null default now(),
  primary key (profil_id, evenement_id)
);

-- -----------------------------------------------------------------------------
-- 5. Bibliothèque physique
-- -----------------------------------------------------------------------------
create table public.livre (
  id          uuid primary key default gen_random_uuid(),
  titre       text not null,
  auteur      text,
  categorie   public.categorie_livre not null,
  stock_total integer not null default 1 check (stock_total >= 0),
  created_at  timestamptz not null default now()
);

create table public.emprunt (
  id                    uuid primary key default gen_random_uuid(),
  livre_id              uuid not null references public.livre (id),
  profil_id             uuid not null references public.profil (id),
  date_demande          timestamptz not null default now(),
  date_emprunt          date,
  date_retour_prevue    date,
  date_retour_effective date,
  statut                public.statut_emprunt not null default 'DEMANDE',
  valide_par            uuid references public.profil (id),
  created_at            timestamptz not null default now(),
  constraint emprunt_dates_ck check (
    (statut not in ('EN_COURS', 'RENDU') or (date_emprunt is not null and date_retour_prevue is not null))
    and (statut <> 'RENDU' or date_retour_effective is not null)
  )
);

-- -----------------------------------------------------------------------------
-- 6. Archives, médiathèque et publications
-- -----------------------------------------------------------------------------
-- Dossier d'archives (ex. « Ramadan 2026 ») : regroupe photos, publications et médias
create table public.dossier (
  id          uuid primary key default gen_random_uuid(),
  titre       text not null,
  description text,
  couverture  text,
  cree_par    uuid references public.profil (id) on delete set null,
  created_at  timestamptz not null default now()
);

create table public.photo (
  id         uuid primary key default gen_random_uuid(),
  dossier_id uuid not null references public.dossier (id) on delete cascade,
  image      text not null,
  legende    text,
  ajoute_par uuid references public.profil (id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.contenu_mediatheque (
  id          uuid primary key default gen_random_uuid(),
  ajoute_par  uuid not null references public.profil (id),
  titre       text not null,
  type        public.type_media not null,          -- format
  categorie   public.categorie_media not null default 'AUTRE',
  dossier_id  uuid references public.dossier (id) on delete set null,
  description text,
  auteur      text,
  image       text,
  lien        text not null,
  created_at  timestamptz not null default now()
);

create table public.publication (
  id               uuid primary key default gen_random_uuid(),
  auteur_id        uuid not null references public.profil (id),
  commission_id    uuid references public.commission (id),   -- vide = publication du bureau
  dossier_id       uuid references public.dossier (id) on delete set null,
  titre            text not null,
  contenu          text not null,
  image            text,
  lien_video       text,
  date_publication timestamptz not null default now(),
  created_at       timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 7. Boutique et paiements
-- -----------------------------------------------------------------------------
create table public.produit (
  id          uuid primary key default gen_random_uuid(),
  nom         text not null,
  description text,
  categorie   public.categorie_produit not null,
  prix        numeric(12, 2) not null check (prix >= 0),
  stock       integer not null default 0 check (stock >= 0),
  image       text,
  actif       boolean not null default true,
  created_at  timestamptz not null default now()
);

create table public.commande (
  id            uuid primary key default gen_random_uuid(),
  profil_id     uuid not null references public.profil (id),
  date_commande timestamptz not null default now(),
  statut        public.statut_commande not null default 'EN_ATTENTE',
  created_at    timestamptz not null default now()
);

create table public.ligne_commande (
  commande_id   uuid not null references public.commande (id) on delete cascade,
  produit_id    uuid not null references public.produit (id),
  quantite      integer not null check (quantite > 0),
  prix_unitaire numeric(12, 2) not null check (prix_unitaire >= 0),
  created_at    timestamptz not null default now(),
  primary key (commande_id, produit_id)
);

create table public.paiement (
  id                    uuid primary key default gen_random_uuid(),
  profil_id             uuid not null references public.profil (id),
  commande_id           uuid unique references public.commande (id),
  type                  public.type_paiement not null,
  montant               numeric(12, 2) not null check (montant > 0),
  moyen                 public.moyen_paiement not null,
  reference_transaction text not null,
  statut                public.statut_paiement not null default 'EN_ATTENTE',
  date_paiement         timestamptz not null default now(),
  mois                  smallint check (mois between 1 and 12),
  annee                 smallint,
  anonyme               boolean not null default false,
  valide_par            uuid references public.profil (id),
  created_at            timestamptz not null default now(),
  -- une cotisation a un mois et une année ; les autres paiements n'en ont pas
  constraint paiement_cotisation_ck check (
    (type = 'COTISATION' and mois is not null and annee is not null)
    or (type <> 'COTISATION' and mois is null and annee is null)
  ),
  -- un paiement de commande est lié à sa commande, et seulement lui
  constraint paiement_commande_ck check ((type = 'COMMANDE') = (commande_id is not null)),
  -- seul un don peut être anonyme
  constraint paiement_anonyme_ck check (not anonyme or type = 'DON')
);

-- pas deux cotisations confirmées pour le même mois
create unique index paiement_cotisation_unique_idx
  on public.paiement (profil_id, annee, mois)
  where type = 'COTISATION' and statut = 'CONFIRME';

-- -----------------------------------------------------------------------------
-- 8. Planning de la mosquée
-- -----------------------------------------------------------------------------
create table public.tache (
  id             uuid primary key default gen_random_uuid(),
  nom            text not null,
  type           public.type_tache not null,
  heure_debut    time,
  responsable_id uuid references public.profil (id) on delete set null,
  created_at     timestamptz not null default now()
);

create table public.affectation (
  id         uuid primary key default gen_random_uuid(),
  tache_id   uuid not null references public.tache (id) on delete cascade,
  profil_id  uuid not null references public.profil (id) on delete cascade,
  jour       public.jour not null,
  priere     public.priere,
  created_at timestamptz not null default now(),
  constraint affectation_unique unique nulls not distinct (tache_id, profil_id, jour, priere)
);

-- -----------------------------------------------------------------------------
-- 9. Notifications et paramètres
-- -----------------------------------------------------------------------------
create table public.abonnement_push (
  id         uuid primary key default gen_random_uuid(),
  profil_id  uuid not null references public.profil (id) on delete cascade,
  endpoint   text not null unique,
  cle_p256dh text not null,
  cle_auth   text not null,
  created_at timestamptz not null default now()
);

-- Réglages modifiables sans toucher au code ; chacun est géré par une commission
create table public.parametre (
  cle        text primary key,
  valeur     text not null,
  gere_par   public.code_commission not null,
  created_at timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 10. Index sur les clés étrangères (PostgreSQL ne les crée pas automatiquement)
-- -----------------------------------------------------------------------------
create index on public.commission (president_id);
create index on public.adhesion (commission_id);
create index on public.cours (commission_id);
create index on public.seance (cours_id);
create index on public.inscription_cours (cours_id);
create index on public.annonce_cours (cours_id);
create index on public.annonce_cours (auteur_id);
create index on public.evenement (commission_id);
create index on public.participation (evenement_id);
create index on public.emprunt (livre_id);
create index on public.emprunt (profil_id);
create index on public.emprunt (valide_par);
create index on public.support_cours (cours_id);
create index on public.suivi_seance (seance_id);
create index on public.dossier (cree_par);
create index on public.photo (dossier_id);
create index on public.photo (ajoute_par);
create index on public.contenu_mediatheque (ajoute_par);
create index on public.contenu_mediatheque (dossier_id);
create index on public.publication (auteur_id);
create index on public.publication (dossier_id);
create index on public.publication (commission_id);
create index on public.commande (profil_id);
create index on public.ligne_commande (produit_id);
create index on public.paiement (profil_id);
create index on public.paiement (valide_par);
create index on public.tache (responsable_id);
create index on public.affectation (tache_id);
create index on public.affectation (profil_id);
create index on public.abonnement_push (profil_id);
