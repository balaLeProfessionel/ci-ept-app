# Modèle relationnel (MLD) – Application CI-EPT

> Traduction du diagramme de classes (`diagramme-classes.drawio`) et de la spécification (`specification-diagramme-classes.md`) en tables PostgreSQL (Supabase).
> Mis en œuvre par les migrations de `supabase/migrations/` (26 tables).

## 1. Conventions

* Noms de tables et de colonnes en `snake_case`, au singulier.
* **Clé primaire** : `id uuid` générée (`gen_random_uuid()`), sauf mention contraire (clé composée ou clé naturelle).
* **Clé étrangère** : préfixée par `#` dans la notation textuelle, suffixée par `_id` dans les noms de colonnes.
* Chaque table possède aussi `created_at timestamptz NOT NULL DEFAULT now()` (non répété ci-dessous).
* Montants en FCFA : `numeric(12,2)`, un décimal **exact** (jamais `double precision`, qui produit des erreurs d'arrondi).
* Dates seules : `date` ; dates avec heure : `timestamptz` ; heures seules : `time`.
* Les attributs **dérivés** du diagramme (`/nb_disponibles`, `/total`) ne sont pas stockés : ils sont calculés par des **vues** (§6).

---

## 2. Notation textuelle

Clé primaire en **gras**, clé étrangère précédée de `#`.

```
PROFIL               (**id**, prenom, nom, email, telephone, genre, classe, role, date_inscription)
COMMISSION           (**id**, code, nom, description, #president_id)
ADHESION             (**#profil_id, #commission_id**, date_adhesion)

COURS                (**id**, #commission_id, titre, description, categorie, formateur,
                      date_debut, statut, reserve_a, lien_whatsapp)
SEANCE               (**id**, #cours_id, titre, date, statut, enregistrement_url, quiz_url)
INSCRIPTION_COURS    (**#profil_id, #cours_id**, date_inscription)
ANNONCE_COURS        (**id**, #cours_id, #auteur_id, message, type, date_publication)
SUPPORT_COURS        (**id**, #cours_id, titre, description, fichier, taille_ko)
SUIVI_SEANCE         (**#profil_id, #seance_id**, ecoutee_le, quiz_reussi)

EVENEMENT            (**id**, #commission_id, titre, categorie, date_debut, date_fin,
                      lieu, theme, description)
PARTICIPATION        (**#profil_id, #evenement_id**, date_inscription)

LIVRE                (**id**, titre, auteur, categorie, stock_total)
EMPRUNT              (**id**, #livre_id, #profil_id, date_demande, date_emprunt,
                      date_retour_prevue, date_retour_effective, statut, #valide_par)

DOSSIER              (**id**, titre, description, couverture, #cree_par)
PHOTO                (**id**, #dossier_id, image, legende, #ajoute_par)
CONTENU_MEDIATHEQUE  (**id**, #ajoute_par, #dossier_id, titre, type, categorie, description,
                      auteur, image, lien)
PUBLICATION          (**id**, #auteur_id, #commission_id, #dossier_id, titre, contenu, image,
                      lien_video, date_publication)

PRODUIT              (**id**, nom, description, categorie, prix, stock, image, actif)
COMMANDE             (**id**, #profil_id, date_commande, statut)
LIGNE_COMMANDE       (**#commande_id, #produit_id**, quantite, prix_unitaire)
PAIEMENT             (**id**, #profil_id, #commande_id, type, montant, moyen,
                      reference_transaction, statut, date_paiement, mois, annee,
                      anonyme, #valide_par)

TACHE                (**id**, nom, type, heure_debut, #responsable_id)
AFFECTATION          (**id**, #tache_id, #profil_id, jour, priere)

ABONNEMENT_PUSH      (**id**, #profil_id, endpoint, cle_p256dh, cle_auth)
PARAMETRE            (**cle**, valeur, gere_par)
```

---

## 3. Passage du diagramme de classes aux tables

| Élément du diagramme | Traduction |
|---|---|
| Classe | Une table |
| Association 1 — 0..\* | Clé étrangère côté « plusieurs » (ex. `cours.commission_id`) |
| Association 0..1 — 0..\* | Clé étrangère **nullable** côté « plusieurs » (ex. `commission.president_id`) |
| Classes d'association `Adhesion`, `InscriptionCours`, `Participation`, `SuiviSeance` | Tables de liaison à **clé primaire composée** (un membre ne s'inscrit qu'une fois) |
| Composition (`Cours ◆ Seance`, `Cours ◆ AnnonceCours`, `Cours ◆ SupportCours`, `Dossier ◆ Photo`, `Commande ◆ LigneCommande`) | Clé étrangère `NOT NULL` avec `ON DELETE CASCADE` |
| Attribut de type `Profil` (`valide_par`, `responsable`) | Clé étrangère nullable vers `profil` |
| Énumération | Type `enum` PostgreSQL (§5) |
| `Profil` lié à Supabase Auth | `profil.id` = `auth.users.id` (relation 1–1) |
| Panier | Aucune table : il est gardé dans l'application |

---

## 4. Détail des tables

### 4.1 Utilisateurs et commissions

**profil**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK**, FK → `auth.users(id)` ON DELETE CASCADE |
| prenom | text | NOT NULL |
| nom | text | NOT NULL |
| email | text | NOT NULL, UNIQUE |
| telephone | text | |
| genre | genre | NOT NULL |
| classe | text | nullable (ex. « DIC1 Génie informatique ») |
| role | role | NOT NULL DEFAULT `'MEMBRE'` |
| date_inscription | timestamptz | NOT NULL DEFAULT now() |

**commission**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| code | code_commission | NOT NULL, **UNIQUE** |
| nom | text | NOT NULL |
| description | text | |
| president_id | uuid | FK → `profil(id)` ON DELETE SET NULL, nullable |

**adhesion**

| Colonne | Type | Contraintes |
|---|---|---|
| profil_id | uuid | **PK**, FK → `profil(id)` ON DELETE CASCADE |
| commission_id | uuid | **PK**, FK → `commission(id)` ON DELETE CASCADE |
| date_adhesion | date | NOT NULL DEFAULT current_date |

### 4.2 Cours

**cours**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| commission_id | uuid | NOT NULL, FK → `commission(id)` |
| titre | text | NOT NULL |
| description | text | |
| categorie | categorie_cours | NOT NULL |
| formateur | text | |
| date_debut | date | |
| statut | statut_cours | NOT NULL DEFAULT `'A_VENIR'` |
| reserve_a | genre | nullable (vide = cours mixte) |
| lien_whatsapp | text | |

**seance**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| cours_id | uuid | NOT NULL, FK → `cours(id)` ON DELETE CASCADE |
| titre | text | NOT NULL |
| date | timestamptz | NOT NULL |
| statut | statut_seance | NOT NULL DEFAULT `'PREVUE'` |
| enregistrement_url | text | |
| quiz_url | text | |

**inscription_cours**

| Colonne | Type | Contraintes |
|---|---|---|
| profil_id | uuid | **PK**, FK → `profil(id)` ON DELETE CASCADE |
| cours_id | uuid | **PK**, FK → `cours(id)` ON DELETE CASCADE |
| date_inscription | timestamptz | NOT NULL DEFAULT now() |

**annonce_cours**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| cours_id | uuid | NOT NULL, FK → `cours(id)` ON DELETE CASCADE |
| auteur_id | uuid | NOT NULL, FK → `profil(id)` |
| message | text | NOT NULL |
| type | type_annonce | NOT NULL DEFAULT `'INFO'` |
| date_publication | timestamptz | NOT NULL DEFAULT now() |

**support_cours**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| cours_id | uuid | NOT NULL, FK → `cours(id)` ON DELETE CASCADE |
| titre | text | NOT NULL |
| description | text | |
| fichier | text | NOT NULL (chemin `<cours_id>/<fichier>` dans l'espace `supports-cours`) |
| taille_ko | integer | CHECK (`taille_ko >= 0`) |

**suivi_seance**

| Colonne | Type | Contraintes |
|---|---|---|
| profil_id | uuid | **PK**, FK → `profil(id)` ON DELETE CASCADE |
| seance_id | uuid | **PK**, FK → `seance(id)` ON DELETE CASCADE |
| ecoutee_le | timestamptz | nullable |
| quiz_reussi | boolean | NOT NULL DEFAULT false |

### 4.3 Événements

**evenement**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| commission_id | uuid | NOT NULL, FK → `commission(id)` |
| titre | text | NOT NULL |
| categorie | categorie_evenement | NOT NULL |
| date_debut | timestamptz | NOT NULL |
| date_fin | timestamptz | NOT NULL, CHECK (`date_fin >= date_debut`) |
| lieu | text | |
| theme | text | |
| description | text | |

**participation**

| Colonne | Type | Contraintes |
|---|---|---|
| profil_id | uuid | **PK**, FK → `profil(id)` ON DELETE CASCADE |
| evenement_id | uuid | **PK**, FK → `evenement(id)` ON DELETE CASCADE |
| date_inscription | timestamptz | NOT NULL DEFAULT now() |

### 4.4 Bibliothèque physique

**livre**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| titre | text | NOT NULL |
| auteur | text | |
| categorie | categorie_livre | NOT NULL |
| stock_total | integer | NOT NULL DEFAULT 1, CHECK (`stock_total >= 0`) |

**emprunt**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| livre_id | uuid | NOT NULL, FK → `livre(id)` |
| profil_id | uuid | NOT NULL, FK → `profil(id)` |
| date_demande | timestamptz | NOT NULL DEFAULT now() |
| date_emprunt | date | nullable (renseignée à la validation) |
| date_retour_prevue | date | nullable |
| date_retour_effective | date | nullable |
| statut | statut_emprunt | NOT NULL DEFAULT `'DEMANDE'` |
| valide_par | uuid | FK → `profil(id)`, nullable |

CHECK : si `statut = 'EN_COURS'` ou `'RENDU'`, alors `date_emprunt` et `date_retour_prevue` sont renseignées ; si `statut = 'RENDU'`, alors `date_retour_effective` est renseignée.

### 4.5 Archives, médiathèque et publications

**dossier**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| titre | text | NOT NULL |
| description | text | |
| couverture | text | |
| cree_par | uuid | FK → `profil(id)` ON DELETE SET NULL, nullable |

**photo**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| dossier_id | uuid | NOT NULL, FK → `dossier(id)` ON DELETE CASCADE |
| image | text | NOT NULL |
| legende | text | |
| ajoute_par | uuid | FK → `profil(id)` ON DELETE SET NULL, nullable |

**contenu_mediatheque**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| ajoute_par | uuid | NOT NULL, FK → `profil(id)` |
| titre | text | NOT NULL |
| type | type_media | NOT NULL (format) |
| categorie | categorie_media | NOT NULL DEFAULT `'AUTRE'` |
| dossier_id | uuid | FK → `dossier(id)` ON DELETE SET NULL, nullable |
| description | text | |
| auteur | text | (intervenant) |
| image | text | |
| lien | text | NOT NULL |

**publication**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| auteur_id | uuid | NOT NULL, FK → `profil(id)` |
| commission_id | uuid | FK → `commission(id)`, nullable (vide = publication du bureau) |
| dossier_id | uuid | FK → `dossier(id)` ON DELETE SET NULL, nullable |
| titre | text | NOT NULL |
| contenu | text | NOT NULL |
| image | text | |
| lien_video | text | |
| date_publication | timestamptz | NOT NULL DEFAULT now() |

### 4.6 Boutique et paiements

**produit**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| nom | text | NOT NULL |
| description | text | |
| categorie | categorie_produit | NOT NULL |
| prix | numeric(12,2) | NOT NULL, CHECK (`prix >= 0`) |
| stock | integer | NOT NULL DEFAULT 0, CHECK (`stock >= 0`) |
| image | text | |
| actif | boolean | NOT NULL DEFAULT true |

**commande**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| profil_id | uuid | NOT NULL, FK → `profil(id)` |
| date_commande | timestamptz | NOT NULL DEFAULT now() |
| statut | statut_commande | NOT NULL DEFAULT `'EN_ATTENTE'` |

**ligne_commande**

| Colonne | Type | Contraintes |
|---|---|---|
| commande_id | uuid | **PK**, FK → `commande(id)` ON DELETE CASCADE |
| produit_id | uuid | **PK**, FK → `produit(id)` |
| quantite | integer | NOT NULL, CHECK (`quantite > 0`) |
| prix_unitaire | numeric(12,2) | NOT NULL, CHECK (`prix_unitaire >= 0`) |

La clé composée garantit **une ligne par produit** dans une commande.

**paiement**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| profil_id | uuid | NOT NULL, FK → `profil(id)` |
| commande_id | uuid | FK → `commande(id)`, nullable, **UNIQUE** |
| type | type_paiement | NOT NULL |
| montant | numeric(12,2) | NOT NULL, CHECK (`montant > 0`) |
| moyen | moyen_paiement | NOT NULL |
| reference_transaction | text | NOT NULL |
| statut | statut_paiement | NOT NULL DEFAULT `'EN_ATTENTE'` |
| date_paiement | timestamptz | NOT NULL DEFAULT now() |
| mois | smallint | nullable, CHECK (`mois BETWEEN 1 AND 12`) |
| annee | smallint | nullable |
| anonyme | boolean | NOT NULL DEFAULT false |
| valide_par | uuid | FK → `profil(id)`, nullable |

Contraintes de cohérence selon le type :

* `COTISATION` ⇔ `mois` et `annee` renseignés ;
* `COMMANDE` ⇔ `commande_id` renseigné ;
* `anonyme = true` seulement pour un `DON` ;
* **index unique partiel** sur (`profil_id`, `mois`, `annee`) `WHERE type = 'COTISATION' AND statut = 'CONFIRME'` : pas deux cotisations confirmées pour le même mois.

### 4.7 Planning de la mosquée

**tache**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| nom | text | NOT NULL |
| type | type_tache | NOT NULL |
| heure_debut | time | nullable |
| responsable_id | uuid | FK → `profil(id)` ON DELETE SET NULL, nullable |

**affectation**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| tache_id | uuid | NOT NULL, FK → `tache(id)` ON DELETE CASCADE |
| profil_id | uuid | NOT NULL, FK → `profil(id)` ON DELETE CASCADE |
| jour | jour | NOT NULL |
| priere | priere | nullable |

UNIQUE NULLS NOT DISTINCT (`tache_id`, `profil_id`, `jour`, `priere`) : un membre n'est affecté qu'une fois à une tâche donnée, le même jour et pour la même prière.

### 4.8 Notifications et paramètres

**abonnement_push**

| Colonne | Type | Contraintes |
|---|---|---|
| id | uuid | **PK** |
| profil_id | uuid | NOT NULL, FK → `profil(id)` ON DELETE CASCADE |
| endpoint | text | NOT NULL, **UNIQUE** |
| cle_p256dh | text | NOT NULL |
| cle_auth | text | NOT NULL |

**parametre**

| Colonne | Type | Contraintes |
|---|---|---|
| cle | text | **PK** |
| valeur | text | NOT NULL |
| gere_par | code_commission | NOT NULL (commission autorisée à le modifier) |

Valeurs initiales : `MONTANT_COTISATION = 1000.00`, `RAPPEL_JOUR = 5`, `RAPPEL_MESSAGE = (texte)`, `RAPPEL_ACTIF = true` (gérés par `FINANCE`) ; `HORAIRES_PRIERE_IMAGE = ''` (géré par `MOSQUEE`).

### 4.9 Fichiers (Supabase Storage)

| Espace | Accès | Contenu |
|---|---|---|
| `images` | lecture publique ; ajout par les administrateurs | photos des produits, photos d'archives, couvertures, affiche des horaires de prière |
| `supports-cours` | privé : inscrits du cours (lecture), Formation (gestion) | PDF des cours, rangés par `<cours_id>/` |

---

## 5. Types énumérés

| Type | Valeurs |
|---|---|
| `role` | `AMIR`, `SECRETAIRE_GENERAL`, `MEMBRE` |
| `genre` | `HOMME`, `FEMME` |
| `code_commission` | `MOSQUEE`, `FORMATION`, `FINANCE`, `SOCIALE`, `RELATIONS_EXT`, `AUDIOVISUEL`, `FEMININE` |
| `statut_cours` | `A_VENIR`, `EN_COURS`, `TERMINE`, `ANNULE` |
| `statut_seance` | `PREVUE`, `REPORTEE`, `ANNULEE`, `TERMINEE` |
| `type_annonce` | `INFO`, `RAPPEL`, `REPORT`, `ANNULATION` |
| `statut_emprunt` | `DEMANDE`, `EN_COURS`, `RENDU`, `REFUSE` |
| `type_media` | `LIVRE_NUMERIQUE`, `AUDIO`, `VIDEO`, `DOCUMENT` |
| `categorie_media` | `CONFERENCE`, `BAYAAN`, `KHOUTBA`, `RECITATION`, `AUTRE` |
| `statut_commande` | `EN_ATTENTE`, `VALIDEE`, `PRETE`, `RETIREE`, `ANNULEE` |
| `type_paiement` | `COTISATION`, `DON`, `COMMANDE` |
| `moyen_paiement` | `WAVE`, `ORANGE_MONEY` |
| `statut_paiement` | `EN_ATTENTE`, `CONFIRME`, `REJETE` |
| `type_tache` | `ADHAN`, `IMAMAT`, `RAMADAN` |
| `jour` | `LUNDI`, `MARDI`, `MERCREDI`, `JEUDI`, `VENDREDI`, `SAMEDI`, `DIMANCHE` |
| `priere` | `FAJR`, `DHUHR`, `ASR`, `MAGHRIB`, `ISHA`, `JUMUA` |
| `categorie_cours` | `TAJWID`, `TAFSIR`, `FIQH`, `AQIDA`, `HADITH`, `SIRA`, `LANGUE_ARABE`, `AUTRE` |
| `categorie_evenement` | `CONFERENCE`, `SEMINAIRE`, `RAMADAN`, `SORTIE`, `SOCIAL`, `AUTRE` |
| `categorie_livre` | `CORAN_TAFSIR`, `HADITH`, `FIQH`, `AQIDA`, `SIRA_HISTOIRE`, `SPIRITUALITE`, `LANGUE_ARABE`, `AUTRE` |
| `categorie_produit` | `VETEMENT`, `CONSOMMABLE`, `ACCESSOIRE`, `EVENEMENT`, `AUTRE` |

---

## 6. Vues (attributs dérivés)

| Vue | Contenu |
|---|---|
| `v_livre_disponibilite` | `livre.*` + `nb_disponibles = stock_total − (nombre d'emprunts EN_COURS du livre)` |
| `v_commande_total` | `commande.*` + `total = Σ (quantite × prix_unitaire)` des lignes |
| `v_progression_cours` | pour le membre connecté et chaque cours : `nb_seances`, `nb_ecoutees`, `nb_quiz`, `nb_quiz_reussis` |
| `v_profil_public` | `id`, `prenom`, `nom` de tous les membres (sans email ni téléphone) |

---

## 7. Règles gérées en base (triggers et fonctions)

| Règle | Mise en œuvre |
|---|---|
| Création du profil à l'inscription | Trigger sur `auth.users` qui insère la ligne `profil` |
| Inscription à un cours réservé à un genre | Trigger sur `inscription_cours` : refus si `cours.reserve_a` est renseigné et différent de `profil.genre` |
| Validation d'un emprunt | Refus si `nb_disponibles = 0` ; renseigne `date_emprunt` et `date_retour_prevue = date_emprunt + 1 mois` |
| Renouvellement d'un emprunt | `date_retour_prevue` repoussée d'un mois (seulement si `EN_COURS`) |
| Prix copié dans la ligne de commande | `prix_unitaire` rempli avec `produit.prix` à l'insertion |
| Validation d'une commande | Passage à `VALIDEE` : décrémente `produit.stock` de chaque ligne, refus si le stock est insuffisant |
| Retrait d'une commande | `VALIDEE` → `PRETE` → `RETIREE`, par le président Finance |
| Progression | Un membre ne coche que les séances des cours où il est inscrit |
| Montant d'une cotisation | `montant` doit valoir `parametre.MONTANT_COTISATION` |
| Montant d'un paiement de commande | `montant` doit valoir le total de la commande |
| Notification aux inscrits | Trigger sur `annonce_cours` qui déclenche l'envoi Web Push (Edge Function) |
| Rappel mensuel de cotisation | Tâche `pg_cron` quotidienne : si `RAPPEL_ACTIF` et que le jour du mois vaut `RAPPEL_JOUR`, envoi à tous les abonnements |

Les règles d'accès (qui peut lire et écrire quoi) sont définies par des **politiques RLS** sur chaque table, conformément au tableau des permissions de la spécification (§2), dans `20261210120200_securite.sql` ; celles des fichiers sont dans `20261210120400_stockage.sql`.
