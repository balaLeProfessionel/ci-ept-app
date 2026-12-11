# CI-EPT — Application du Comité Islamique de l'École Polytechnique de Thiès

Application web progressive (PWA) développée pour centraliser et digitaliser les activités du **Comité Islamique de l'École Polytechnique de Thiès (CI-EPT)** : horaires de prière, cours islamiques, conférences, boutique, médiathèque, cotisations, planning partagé et notifications.


---

## ✨ Fonctionnalités principales

- 🕌 **Horaires de prière**
- 📖 **Cours islamiques** — contenus audio (khoutba, récitations coraniques) en streaming
- 🎥 **Conférences** — redirection vers YouTube pour les vidéos
- 🛍️ **Boutique** — vente de produits, en remplacement des formulaires Google Forms
- 📚 **Médiathèque** — gestion des emprunts avec notifications aux emprunteurs
- 💰 **Dons & cotisations** — suivi des contributions mensuelles
- 📅 **Planning partagé** — rosters adhan, imamat, activités du Ramadan
- 🔔 **Notifications push** — via Service Worker (Web Push)
- 📤 **Partage social** — via la Web Share API (WhatsApp et autres)

Chaque commission (Mosquée, Formation, Finance, Audiovisuel, Relations Extérieures, Sociale, Féminine) gère uniquement sa propre section de l'application, sous la supervision de l'Amiir et du secrétaire général.

---

## 🛠️ Stack technique

| Domaine | Technologie |
|---|---|
| Frontend | React + Vite (PWA) |
| Langage | TypeScript |
| Backend / BDD | Supabase (PostgreSQL, Auth, Storage, RLS) |
| Hébergement frontend | Vercel |
| Médias | Supabase Storage |
| Notifications | Web Push / Service Worker |


---

## 🚀 Setup — Installation du projet

Le dépôt contient deux parties :

* `frontend/` : l'application PWA (React + Vite) ;
* `backend/` : la base Supabase (migrations, règles d'accès, stockage, tests SQL).

### Prérequis

- [Node.js](https://nodejs.org/) 20 ou plus
- [Docker](https://www.docker.com/) (pour la base locale)
- Git

### 1. Cloner le dépôt

```bash
git clone <url-du-repo>
cd ci-ept-app
```

### 2. Lancer la base en local

```bash
cd backend
npm install
npm run db:start
```

La première fois, Docker télécharge les images (quelques minutes). La commande affiche une `API URL` et une `anon key` **locales**. Supabase Studio est alors disponible sur `http://127.0.0.1:54323`.

| Commande (dans `backend/`) | Rôle |
|---|---|
| `npm run db:start` / `npm run db:stop` | Démarrer / arrêter la base locale |
| `npm run db:reset` | Recréer la base et rejouer toutes les migrations |
| `npm test` | Lancer les tests SQL (pgTAP) |
| `npm run lint` | Vérifier les fonctions SQL |
| `npm run types` | Régénérer les types TypeScript du frontend |
| `npm run db:diff -- nom_du_changement` | Créer une migration à partir des changements locaux |
| `npm run db:push` | Envoyer les migrations sur le projet Supabase en ligne |

**Données de démonstration** : en local, `db:start` et `db:reset` chargent `backend/supabase/seed.sql` (cours, séances, boutique, bibliothèque, paiements…). Ces données ne sont jamais envoyées en ligne par `db:push`. Comptes disponibles, tous avec le mot de passe `CiEpt-local-2026` :

| Email | Rôle |
|---|---|
| `amir@ci-ept.test` | Amir (administrateur) |
| `finance@ci-ept.test` | Président de la commission Finance |
| `formation@ci-ept.test` | Présidente de la commission Formation |
| `mosquee@ci-ept.test` | Président de la commission Mosquée |
| `membre@ci-ept.test` | Membre (inscrit aux cours, commande en cours) |
| `membre2@ci-ept.test` | Membre (sœur, sans classe renseignée) |

### 3. Configurer et lancer le frontend

```bash
cd frontend
npm install
cp .env.example .env.local
```

Renseigne dans `.env.local` l'URL et la clé `anon` affichées par `npm run db:start` (ou celles du projet en ligne dans `.env`). Ces fichiers ne sont **jamais** commités ; n'y mets que des valeurs publiques (jamais la clé `service_role`).

```bash
npm run dev
```

L'application est disponible sur `http://localhost:5173`.

Variante conteneurisée du frontend (depuis la racine du dépôt) :

```bash
docker compose up --build
```

### 4. Créer le premier administrateur

En local, le compte `amir@ci-ept.test` est déjà administrateur (données de démonstration). Sur un projet en ligne, suivre la procédure de [`docs/deploiement.md`](docs/deploiement.md#créer-le-premier-administrateur-sur-un-projet-en-ligne).

### 5. Déploiement

Préproduction (`develop`) et production (`main`) : Vercel pour le site, Supabase en ligne pour la base, migrations envoyées automatiquement par GitHub Actions. Voir [`docs/deploiement.md`](docs/deploiement.md).

---

## 📁 Structure du projet

```
ci-ept-app/
├── frontend/                  # Application PWA
│   ├── src/
│   │   ├── app/               # Point d'entrée, routes, mise en page
│   │   ├── features/          # Un dossier par module (cours, boutique, archives…)
│   │   ├── shared/            # Composants communs, charte graphique, client Supabase
│   │   ├── config/            # Variables d'environnement
│   │   └── types/             # Types générés depuis la base
│   ├── Dockerfile, nginx.conf # Image de production (fichiers statiques servis par nginx)
│   └── .env.example           # Modèle des variables d'environnement
├── backend/
│   └── supabase/
│       ├── migrations/        # Schéma, fonctions, règles d'accès, données initiales, stockage
│       ├── tests/             # Tests SQL automatisés (pgTAP)
│       └── config.toml        # Configuration de la base locale
├── docs/                      # Spécification, diagrammes (draw.io), modèle relationnel
├── .github/workflows/ci.yml   # Vérification automatique à chaque push
└── docker-compose.yml         # Frontend conteneurisé
```

Les règles de développement (modularité, configuration, sécurité) sont décrites dans `CLAUDE.md`.

---

## 🤝 Contribuer

Ce projet est développé par et pour la communauté du CI-EPT. Si tu rejoins l'équipe de développement :

1. Récupère les accès Supabase auprès du responsable technique du projet
2. Crée une branche depuis `develop` pour ta fonctionnalité (`git checkout -b feature/nom-de-la-fonctionnalite develop`)
3. Fais des commits clairs et réguliers
4. Vérifie que la CI passe (lint, build, tests SQL), puis ouvre une pull request vers `develop`


---

##  Licence

Projet interne au Comité Islamique de l'École Polytechnique de Thiès (CI-EPT).