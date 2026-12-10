# Spécification du diagramme de classes – Application CI-EPT

> Version finale validée — remplace la première proposition.
> Diagramme associé : [`diagramme-classes.drawio`](./diagramme-classes.drawio) (à ouvrir sur https://app.diagrams.net).

## 1. Objectif général

L'application doit centraliser et digitaliser les activités du Comité Islamique de l'École Polytechnique de Thiès (CI-EPT) : commissions, cours, événements, bibliothèque physique, médiathèque numérique, publications, archives, boutique, cotisations, dons et planning de la mosquée.

Le système conserve les informations des membres, leurs adhésions aux commissions, leurs inscriptions aux cours, leurs participations aux événements, leurs emprunts, leurs commandes et leurs paiements.

**Principe directeur : rester simple.** L'application facilite la vie des membres ; elle ne gère ni sanctions, ni mandats, ni règles complexes.

### Conventions communes à toutes les classes

* Chaque classe possède un identifiant unique `id` et une date de création `created_at` (non représentés dans le diagramme).
* Les montants sont exprimés en **FCFA** et stockés en `Decimal` : un décimal **exact** à 2 chiffres après la virgule (jamais un nombre à virgule flottante, qui produit des erreurs d'arrondi).
* Les permissions sont contrôlées **côté serveur** (règles RLS Supabase) et ne dépendent jamais uniquement de l'affichage frontend.

---

## 2. Gestion des utilisateurs et des rôles

### Classe Profil

`Profil` représente toute personne ayant un compte dans l'application. L'email et le mot de passe sont gérés par **Supabase Auth** : le mot de passe n'est jamais stocké dans `Profil`.

**Attributs**

* `prenom : String`
* `nom : String`
* `email : String` — repris du compte d'authentification.
* `telephone : String`
* `genre : Enum_genre` — **obligatoire** (Homme ou Femme) : il conditionne l'accès aux cours réservés.
* `classe : String [0..1]` — facultatif, ex. « DIC1 Génie informatique ».
* `role : Enum_role` — rôle global (par défaut `MEMBRE`).
* `date_inscription : DateTime`

**Fonctionnalités**

* Créer un compte (ouvert à tous, sans validation).
* Se connecter / se déconnecter.
* Consulter et modifier son profil.
* Adhérer à une ou plusieurs commissions.
* S'inscrire aux cours, participer aux événements.
* Demander l'emprunt d'un livre.
* Cotiser, faire un don, commander des produits.
* Consulter la médiathèque, les publications et le planning.
* Recevoir des notifications push.

### Enum_role

* `AMIR`
* `SECRETAIRE_GENERAL`
* `MEMBRE`

Les présidents de commission ne sont **pas** un rôle de l'enum : un membre est président parce qu'il est désigné comme `president` d'une `Commission` (voir §3). Ajouter une commission ne nécessite donc jamais de modifier l'enum.

### Administrateurs et permissions

Sont **administrateurs** : l'Amir, le Secrétaire général et les présidents de commission.

| Acteur | Droits |
|---|---|
| Amir, Secrétaire général | Tous les droits sur toute l'application. |
| Président Formation | Cours, séances, enregistrements, supports de cours, annonces de cours. |
| Président Finance | Validation des paiements (cotisations, dons) et des commandes de la boutique, suivi du retrait ; gestion des produits ; réglages du rappel de cotisation. |
| Président Mosquée | Planning (tâches et affectations : adhan, imamat, Ramadan) ; bibliothèque physique (livres, validation des emprunts) ; affiche des horaires de prière. |
| Autres présidents | Contenus de leur propre commission (événements, publications, médiathèque) ; archives (dossiers et photos). |
| Membre | Consulter, s'inscrire, payer, commander, demander un emprunt. |

Un président n'a de droits d'écriture que sur la section de **sa** commission. Les commissions sont identifiées par leur `code` (voir §3), et non par leur nom.

---

## 3. Gestion des commissions

### Classe Commission

**Attributs**

* `code : Enum_code_commission` — identifiant fixe et unique de la commission.
* `nom : String` — nom affiché, modifiable librement.
* `description : String`

Le `code` sert à reconnaître une commission de façon fiable : toutes les règles de permission (« le président **Finance** valide les commandes », « le président **Mosquée** gère la bibliothèque »…) s'appuient sur le `code`, jamais sur le `nom`. Renommer une commission ne casse donc aucune permission. Il existe au plus une commission par code.

**Fonctionnalités**

* Créer / modifier une commission (admins globaux).
* Consulter les commissions et leurs membres.
* Désigner le président.
* Consulter les activités (cours, événements, publications) de la commission.

### Classe Adhesion

Lien entre un membre et une commission.

**Attributs**

* `date_adhesion : Date`

### Relations

* **Profil 1 — 0..\* Adhesion 0..\* — 1 Commission** : un membre peut adhérer à plusieurs commissions ; une commission accueille plusieurs membres. Un même membre ne peut adhérer qu'une fois à la même commission.
* **Profil 0..1 — préside — 0..\* Commission** : chaque commission a **un seul président**.
* Les mandats (dates de début/fin, historique des bureaux) **ne sont pas gérés** par l'application.

---

## 4. Gestion des cours

### Classe Cours

**Attributs**

* `titre : String`
* `description : String`
* `categorie : Enum_categorie_cours`
* `formateur : String`
* `date_debut : Date`
* `statut : Enum_statut_cours`
* `reserve_a : Enum_genre [0..1]` — vide = cours mixte ; sinon réservé aux hommes ou aux femmes.
* `lien_whatsapp : String`

**Fonctionnalités**

* Créer / modifier un cours (président Formation, admins globaux).
* Consulter les cours (un membre ne voit que les cours ouverts à son genre).
* S'inscrire / se désinscrire.
* Accéder au groupe WhatsApp.

### Classe InscriptionCours

**Attributs**

* `date_inscription : DateTime`

Inscription libre et immédiate. Un membre ne peut s'inscrire qu'une fois à un même cours, et seulement si `reserve_a` est vide ou égal à son genre.

### Classe Seance

**Attributs**

* `titre : String`
* `date : DateTime`
* `statut : Enum_statut_seance`
* `enregistrement_url : String` — enregistrement audio de la séance.
* `quiz_url : String`

**Fonctionnalités**

* Ajouter / modifier une séance.
* Mettre en ligne l'enregistrement audio après la séance.
* Réécouter l'enregistrement, accéder au quiz.

### Classe SupportCours

Document d'un cours (PDF) : mushaf, fiche de révision… Le fichier est rangé dans l'espace de stockage privé `supports-cours`.

**Attributs**

* `titre : String`
* `description : String`
* `fichier : String` — emplacement du fichier.
* `taille_ko : Integer`

**Fonctionnalités**

* Ajouter / modifier / supprimer un support (président Formation).
* Consulter et télécharger les supports (inscrits du cours).

### Classe SuiviSeance

Progression d'un membre dans un cours. Les quiz restent des **liens externes** (`quiz_url`) : c'est le membre qui coche lui-même.

**Attributs**

* `ecoutee_le : DateTime [0..1]` — le membre a écouté la séance.
* `quiz_reussi : Boolean` — le membre a réussi le quiz.

**Fonctionnalités**

* Marquer une séance comme écoutée, marquer le quiz comme réussi.
* Voir sa progression : séances écoutées (ex. 6 / 12) et quiz réussis (ex. 2 / 5).

Un membre ne suit que les séances des cours où il est inscrit ; il ne voit que sa propre progression.

### Classe AnnonceCours

Informations ponctuelles sur un cours : report, rappel (« cours aujourd'hui »), annulation, information.

**Attributs**

* `message : Text`
* `type : Enum_type_annonce`
* `date_publication : DateTime`

**Fonctionnalités**

* Publier une annonce (président Formation, Amir, Secrétaire général).
* À la publication, une notification push est envoyée **aux inscrits du cours**.

### Relations

* **Profil 1 — 0..\* InscriptionCours 0..\* — 1 Cours**
* **Cours 1 ◆— 0..\* Seance** (composition : une séance n'existe pas sans son cours).
* **Cours 1 ◆— 0..\* AnnonceCours** (composition).
* **Cours 1 ◆— 0..\* SupportCours** (composition).
* **Profil 1 — 0..\* SuiviSeance 0..\* — 1 Seance** : un suivi par membre et par séance.
* **Profil 1 — publie — 0..\* AnnonceCours** (auteur).
* **Commission 1 — organise — 0..\* Cours**.

### Règle d'accès

Les **séances** (enregistrements audio, quiz), les **supports** et les **annonces** d'un cours ne sont visibles que par les **inscrits** de ce cours (et par les administrateurs qui le gèrent).

---

## 5. Gestion des événements

### Classe Evenement

**Attributs**

* `titre : String`
* `categorie : Enum_categorie_evenement`
* `date_debut : DateTime`
* `date_fin : DateTime`
* `lieu : String`
* `theme : String`
* `description : String`

**Fonctionnalités**

* Créer / modifier / supprimer un événement (président de la commission organisatrice, admins globaux).
* Consulter les événements.
* S'inscrire à un événement ; consulter la liste des participants (admins).

### Classe Participation

**Attributs**

* `date_inscription : DateTime`

### Relations

* **Profil 1 — 0..\* Participation 0..\* — 1 Evenement** — pas d'inscription en double.
* **Commission 1 — organise — 0..\* Evenement**.

Règle : `date_fin ≥ date_debut`.

---

## 6. Bibliothèque physique

La bibliothèque physique est gérée par le **président de la commission Mosquée**.

### Classe Livre

**Attributs**

* `titre : String`
* `auteur : String`
* `categorie : Enum_categorie_livre`
* `stock_total : Integer` — nombre d'exemplaires possédés.
* `/nb_disponibles : Integer` — **attribut dérivé** : `stock_total` − nombre d'emprunts `EN_COURS`.

**Fonctionnalités**

* Ajouter / modifier un livre, gérer le stock (président Mosquée).
* Consulter les livres et leur disponibilité.

### Classe Emprunt

**Attributs**

* `date_demande : DateTime`
* `date_emprunt : Date [0..1]` — renseignée à la validation.
* `date_retour_prevue : Date [0..1]` — `date_emprunt` + 1 mois.
* `date_retour_effective : Date [0..1]`
* `statut : Enum_statut_emprunt`
* `valide_par : Profil [0..1]` — gérant ayant validé l'emprunt.

**Cycle de vie**

1. Le membre demande l'emprunt dans l'application → `DEMANDE`.
2. Le président Mosquée valide et remet le livre → `EN_COURS` (le nombre disponible diminue). Ou il refuse → `REFUSE`.
3. Le membre peut **renouveler** : `date_retour_prevue` est repoussée d'un mois.
4. Au retour du livre, le gérant le marque → `RENDU` (le nombre disponible remonte).

**Règles**

* Durée : **1 mois, renouvelable**.
* Pas de sanction, pas de statut « en retard », pas de limite du nombre d'emprunts.
* Un emprunt ne peut être validé que si `nb_disponibles > 0`.

### Relations

* **Profil 1 — 0..\* Emprunt 0..\* — 1 Livre**.

---

## 7. Médiathèque (contenus numériques)

### Classe ContenuMediatheque

Contient notamment les **livres numériques**, ainsi que les audios, vidéos et documents.

**Attributs**

* `titre : String`
* `type : Enum_type_media` — le **format** (audio, vidéo…).
* `categorie : Enum_categorie_media` — le **genre** de contenu (conférence, bayaan, khoutba, récitation).
* `description : String`
* `auteur : String` — l'intervenant.
* `image : String` — illustration.
* `lien : String` — fichier ou lien externe.

**Fonctionnalités**

* Ajouter / modifier un contenu (administrateurs).
* Consulter, filtrer par catégorie et par format, lire / écouter / télécharger.

Pas d'emprunt ni de stock pour les contenus numériques.

### Relation

* **Profil 1 — ajoute — 0..\* ContenuMediatheque** (qui a mis le contenu en ligne).
* **Dossier 0..1 — 0..\* ContenuMediatheque** (voir §8 bis).

---

## 8. Publications

### Classe Publication

Actualités, communiqués, conférences (avec lien YouTube).

**Attributs**

* `titre : String`
* `contenu : Text`
* `image : String [0..1]`
* `lien_video : String [0..1]`
* `date_publication : DateTime`

**Fonctionnalités**

* Créer / modifier / supprimer une publication (administrateurs, pour leur commission).
* Consulter les publications, partager (Web Share API, WhatsApp).

### Relations

* **Profil 1 — rédige — 0..\* Publication** (auteur).
* **Commission 0..1 — 0..\* Publication** (commission émettrice ; vide = publication générale du bureau).
* **Dossier 0..1 — 0..\* Publication** (voir §8 bis).

---

## 8 bis. Archives

Les archives sont **la mémoire du comité**. Elles regroupent les publications (articles), les médias de la médiathèque et des **photos**, rangés dans des **dossiers** (ex. « Ramadan 2026 », « Actions sociales »).

### Classe Dossier

**Attributs**

* `titre : String`
* `description : String`
* `couverture : String [0..1]` — image de couverture.

### Classe Photo

**Attributs**

* `image : String`
* `legende : String [0..1]`

**Fonctionnalités**

* Créer / modifier un dossier, y ajouter des photos (administrateurs).
* Rattacher une publication ou un média à un dossier.
* Consulter les archives : dossiers, articles, photos, médias récents ; rechercher.

### Relations

* **Profil 0..1 — crée — 0..\* Dossier**.
* **Dossier 1 ◆— 0..\* Photo** (composition).
* **Dossier 0..1 — 0..\* Publication** et **Dossier 0..1 — 0..\* ContenuMediatheque**.

Les **témoignages** sont prévus pour une version 2.

---

## 9. Boutique et commandes

### Classe Produit

**Attributs**

* `nom : String`
* `description : String`
* `categorie : Enum_categorie_produit`
* `prix : Decimal`
* `stock : Integer`
* `image : String`
* `actif : Boolean` — produit visible ou non dans la boutique.

**Fonctionnalités**

* Ajouter / modifier un produit, gérer prix et stock (président Finance, admins globaux).
* Consulter et filtrer les produits.

### Panier

Le membre peut regrouper **plusieurs produits** dans un panier avant de commander : ajouter un produit, retirer un produit, modifier une quantité.

Le panier est **gardé dans l'application** (sur l'appareil du membre) : ce n'est pas une classe du modèle et il n'est pas enregistré en base. Il n'est donc pas retrouvé sur un autre appareil. Le panier ne réserve aucun stock.

Quand le membre valide son panier, l'application crée **une seule `Commande`** contenant **une `LigneCommande` par produit**, puis le membre règle le total en **un seul paiement**.

### Classe Commande

**Attributs**

* `date_commande : DateTime`
* `statut : Enum_statut_commande`
* `/total : Decimal` — **dérivé** : somme des `quantite × prix_unitaire` des lignes.

### Classe LigneCommande

**Attributs**

* `quantite : Integer` — strictement positive.
* `prix_unitaire : Decimal` — prix du produit **copié au moment de la commande** (l'historique ne change pas si le prix change).

### Cycle de vie d'une commande

1. Le membre valide son panier : la commande est créée avec toutes ses lignes → `EN_ATTENTE`, puis il paie le total en une fois (voir §10).
2. Le **président Finance** confirme le paiement → `VALIDEE`. **Le stock est décrémenté à ce moment seulement.** Ou il annule → `ANNULEE`.
3. La commande est préparée au local du comité → `PRETE` (« prête au retrait »).
4. Le membre récupère sa commande → `RETIREE`.

La remise se fait uniquement **au local du comité** (la livraison au pavillon et le don ajouté à la commande sont prévus pour une version 2).

Une commande ne peut être validée que si le stock de chaque produit est suffisant.

### Relations

* **Profil 1 — passe — 0..\* Commande**.
* **Commande 1 ◆— 1..\* LigneCommande** (composition).
* **Produit 1 — 0..\* LigneCommande**.
* **Commande 1 — 0..1 Paiement**.

---

## 10. Paiements : cotisations, dons et commandes

Une seule classe gère les trois types de paiement.

### Classe Paiement

**Attributs**

* `type : Enum_type_paiement`
* `montant : Decimal`
* `moyen : Enum_moyen_paiement`
* `reference_transaction : String` — saisie par le membre après le paiement.
* `statut : Enum_statut_paiement`
* `date_paiement : DateTime`
* `mois : Integer [0..1]` et `annee : Integer [0..1]` — uniquement pour une cotisation.
* `anonyme : Boolean` — uniquement pour un don.
* `valide_par : Profil [0..1]` — président Finance ayant validé.

### Fonctionnement (option A : déclaratif + validation)

1. Le membre clique sur le bouton **Wave** ou **Orange Money** (seuls moyens acceptés, pas d'espèces) : il est redirigé vers l'application de paiement.
2. Il paie, revient dans l'application et saisit la **référence de transaction** → `EN_ATTENTE`.
3. Le **président Finance** vérifie et passe le paiement à `CONFIRME` ou `REJETE`.

### Règles

* **Cotisation** : **facultative** ; montant fixe de **1 000 FCFA**, un paiement = **un mois**. Un membre ne peut pas avoir deux cotisations confirmées pour le même mois.
* **Don** : montant libre (> 0). Si `anonyme` est vrai, le nom du donateur est caché partout sauf pour la Finance.
* **Commande** : le montant est égal au total de la commande.
* L'historique des paiements est conservé ; aucun paiement n'est supprimé.

### Relation

* **Profil 1 — effectue — 0..\* Paiement**.

---

## 11. Planning de la mosquée

Le planning est **hebdomadaire** : il est défini par jour de la semaine et **se répète chaque semaine** (par exemple pendant tout le Ramadan).

### Classe Tache

Une tâche à assurer : l'adhan, l'imamat ou une activité du Ramadan (ex. « Préparation Rupture »).

**Attributs**

* `nom : String` — ex. « Préparation Rupture », « Adhan ».
* `type : Enum_tache`
* `heure_debut : Time [0..1]` — heure de démarrage (ex. 18h30).
* `responsable : Profil [0..1]` — responsable de la tâche.

### Classe Affectation

Un membre affecté à une tâche, un jour de la semaine. Plusieurs membres peuvent être affectés à la même tâche le même jour (une équipe).

**Attributs**

* `jour : Enum_jour`
* `priere : Enum_priere [0..1]` — pour l'adhan et l'imamat.

**Fonctionnalités**

* Créer / modifier les tâches et désigner leur responsable (**président Mosquée**).
* Remplir le planning : affecter les membres à chaque tâche, jour par jour (**président Mosquée**).
* Consulter le planning (tous les membres, lecture seule).

**Règle** : un membre ne peut être affecté qu'une fois à la même tâche le même jour (et pour la même prière).

Les indisponibilités et échanges de créneaux **ne sont pas gérés** dans l'application : ils sont signalés dans le groupe WhatsApp des personnes concernées.

### Relations

* **Tache 1 — 0..\* Affectation**.
* **Profil 1 — est affecté — 0..\* Affectation**.
* **Profil 0..1 — est responsable de — 0..\* Tache**.

---

## 12. Notifications et paramètres

### Classe AbonnementPush

Abonnement Web Push d'un appareil (un membre peut avoir plusieurs appareils).

**Attributs**

* `endpoint : String`
* `cle_p256dh : String`
* `cle_auth : String`

Relation : **Profil 1 — 0..\* AbonnementPush**.

### Classe Parametre

Valeurs de configuration **modifiables depuis l'application, sans toucher au code**. Chaque paramètre est géré par une commission (son président, ou un admin global).

| Clé | Valeur par défaut | Géré par |
|---|---|---|
| `MONTANT_COTISATION` | `1000.00` | Finance |
| `RAPPEL_JOUR` | `5` (jour du mois) | Finance |
| `RAPPEL_MESSAGE` | texte du rappel (cotisation facultative) | Finance |
| `RAPPEL_ACTIF` | `oui` | Finance |
| `HORAIRES_PRIERE_IMAGE` | vide | Mosquée |

**Attributs**

* `cle : String` (unique)
* `valeur : String`
* `gere_par : Enum_code_commission` — commission qui peut le modifier.

### Tâches automatiques

| Déclencheur | Action |
|---|---|
| Chaque mois, le jour `RAPPEL_JOUR` (par défaut le **5**), toute l'année, si `RAPPEL_ACTIF` | Notification de rappel de cotisation (texte `RAPPEL_MESSAGE`) à **tous** les utilisateurs de l'application. |
| Publication d'une annonce de cours | Notification aux **inscrits** du cours. |

Le rappel de cotisation est **automatique**, mais le **président Finance** peut modifier ses réglages (jour, message) ou le désactiver.

### Horaires de prière

Pour l'instant, les horaires sont une **simple affiche (photo)** montrée sur l'accueil. Le président Mosquée la remplace quand les horaires changent (paramètre `HORAIRES_PRIERE_IMAGE`). Aucune classe n'est nécessaire.

---

## 13. Énumérations

| Enum | Valeurs |
|---|---|
| `Enum_role` | `AMIR`, `SECRETAIRE_GENERAL`, `MEMBRE` |
| `Enum_code_commission` | `MOSQUEE`, `FORMATION`, `FINANCE`, `SOCIALE`, `RELATIONS_EXT`, `AUDIOVISUEL`, `FEMININE` |
| `Enum_genre` | `HOMME`, `FEMME` |
| `Enum_statut_cours` | `A_VENIR`, `EN_COURS`, `TERMINE`, `ANNULE` |
| `Enum_statut_seance` | `PREVUE`, `REPORTEE`, `ANNULEE`, `TERMINEE` |
| `Enum_type_annonce` | `INFO`, `RAPPEL`, `REPORT`, `ANNULATION` |
| `Enum_statut_emprunt` | `DEMANDE`, `EN_COURS`, `RENDU`, `REFUSE` |
| `Enum_type_media` | `LIVRE_NUMERIQUE`, `AUDIO`, `VIDEO`, `DOCUMENT` |
| `Enum_categorie_media` | `CONFERENCE`, `BAYAAN`, `KHOUTBA`, `RECITATION`, `AUTRE` |
| `Enum_statut_commande` | `EN_ATTENTE`, `VALIDEE`, `PRETE`, `RETIREE`, `ANNULEE` |
| `Enum_type_paiement` | `COTISATION`, `DON`, `COMMANDE` |
| `Enum_moyen_paiement` | `WAVE`, `ORANGE_MONEY` |
| `Enum_statut_paiement` | `EN_ATTENTE`, `CONFIRME`, `REJETE` |
| `Enum_tache` | `ADHAN`, `IMAMAT`, `RAMADAN` |
| `Enum_jour` | `LUNDI`, `MARDI`, `MERCREDI`, `JEUDI`, `VENDREDI`, `SAMEDI`, `DIMANCHE` |
| `Enum_priere` | `FAJR`, `DHUHR`, `ASR`, `MAGHRIB`, `ISHA`, `JUMUA` |
| `Enum_categorie_cours` | `TAJWID`, `TAFSIR`, `FIQH`, `AQIDA`, `HADITH`, `SIRA`, `LANGUE_ARABE`, `AUTRE` |
| `Enum_categorie_evenement` | `CONFERENCE`, `SEMINAIRE`, `RAMADAN`, `SORTIE`, `SOCIAL`, `AUTRE` |
| `Enum_categorie_livre` | `CORAN_TAFSIR`, `HADITH`, `FIQH`, `AQIDA`, `SIRA_HISTOIRE`, `SPIRITUALITE`, `LANGUE_ARABE`, `AUTRE` |
| `Enum_categorie_produit` | `VETEMENT`, `CONSOMMABLE`, `ACCESSOIRE`, `EVENEMENT`, `AUTRE` |

---

## 14. Récapitulatif des relations

| # | Relation | Multiplicité |
|---|---|---|
| 1 | Profil — Adhesion — Commission | 1 — 0..\* / 0..\* — 1 |
| 2 | Profil préside Commission | 0..1 — 0..\* |
| 3 | Commission organise Cours | 1 — 0..\* |
| 4 | Commission organise Evenement | 1 — 0..\* |
| 5 | Commission — Publication | 0..1 — 0..\* |
| 6 | Profil — InscriptionCours — Cours | 1 — 0..\* / 0..\* — 1 |
| 7 | Cours ◆ Seance | 1 — 0..\* |
| 8 | Cours ◆ AnnonceCours | 1 — 0..\* |
| 9 | Profil publie AnnonceCours | 1 — 0..\* |
| 10 | Profil — Participation — Evenement | 1 — 0..\* / 0..\* — 1 |
| 11 | Profil — Emprunt — Livre | 1 — 0..\* / 0..\* — 1 |
| 12 | Profil ajoute ContenuMediatheque | 1 — 0..\* |
| 13 | Profil rédige Publication | 1 — 0..\* |
| 14 | Profil passe Commande | 1 — 0..\* |
| 15 | Commande ◆ LigneCommande | 1 — 1..\* |
| 16 | Produit — LigneCommande | 1 — 0..\* |
| 17 | Commande — Paiement | 1 — 0..1 |
| 18 | Profil effectue Paiement | 1 — 0..\* |
| 19 | Profil est affecté Affectation | 1 — 0..\* |
| 20 | Profil — AbonnementPush | 1 — 0..\* |
| 21 | Tache — Affectation | 1 — 0..\* |
| 22 | Profil est responsable de Tache | 0..1 — 0..\* |
| 23 | Cours ◆ SupportCours | 1 — 0..\* |
| 24 | Profil — SuiviSeance — Seance | 1 — 0..\* / 0..\* — 1 |
| 25 | Profil crée Dossier | 0..1 — 0..\* |
| 26 | Dossier ◆ Photo | 1 — 0..\* |
| 27 | Dossier — Publication | 0..1 — 0..\* |
| 28 | Dossier — ContenuMediatheque | 0..1 — 0..\* |

---

## 15. Consignes d'implémentation (stack React + Supabase)

Le projet n'a pas de backend dédié : il n'y a ni contrôleurs, ni repositories, ni DTO.

1. **Entités** → tables PostgreSQL créées par des migrations versionnées dans `supabase/migrations/`.
2. **Enums** → types `enum` PostgreSQL (les catégories pourront devenir des tables de référence si elles doivent évoluer souvent).
3. **Permissions** → règles **RLS** sur chaque table, conformes au tableau du §2.
4. **Cohérence** (stock des produits, disponibilité des livres, unicité des inscriptions et cotisations, total des commandes) → contraintes, fonctions SQL et triggers.
5. **Profil** → table liée 1–1 à `auth.users`, créée automatiquement à l'inscription.
6. **Fichiers** → Supabase Storage : espace public `images` (produits, photos, couvertures, affiche des horaires) et espace privé `supports-cours` (PDF réservés aux inscrits).
7. **Tâches planifiées et notifications** → `pg_cron` + Edge Function d'envoi Web Push.
8. **Frontend** → appels Supabase regroupés par domaine dans `src/services/`, types dans `src/types/`.
9. Ne pas inventer d'attributs ou de règles absents de cette spécification ; signaler toute ambiguïté avant une modification structurelle.
