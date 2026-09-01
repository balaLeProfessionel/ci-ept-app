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
| Médias | Cloudinary |
| Notifications | Web Push / Service Worker |


---

## 🚀 Setup — Installation du projet

### Prérequis

- [Node.js](https://nodejs.org/) installé sur ta machine
- Un accès au projet Supabase du CI-EPT (identifiants requis)
- Git installé

### 1. Cloner le dépôt

```bash
git clone <url-du-repo>
cd ci-ept-app
```

### 2. Installer les dépendances

```bash
npm install
```

### 3. Configurer les variables d'environnement

Ce projet utilise Supabase, dont les clés d'accès ne doivent **jamais** être commitées dans Git. Un fichier `.env.example` documente les variables attendues.

Copie ce fichier pour créer ton propre `.env` local :

```bash
cp .env.example .env
```

Puis ouvre `.env` et renseigne les valeurs suivantes (demande-les à un membre de l'équipe si tu ne les as pas) :

```
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
```

⚠️ **Ne partage jamais ces clés en clair sur un canal public** (GitHub, Slack public, etc.). Utilise un canal sécurisé (message privé, gestionnaire de secrets partagé).

⚠️ Le fichier `.env` est ignoré par Git (`.gitignore`) — c'est normal et voulu, il reste local à ta machine.

### 4. Lancer le projet en local

Tu as deux façons de développer, selon ce que tu veux faire.
 
#### Option A — Dev rapide, contre le Supabase distant
 
Simple et suffisant pour la plupart des tâches quotidiennes (front-end, UI, logique métier qui ne touche pas au schéma DB) :
 
```bash
npm run dev
```
 
Le projet est alors accessible sur `http://localhost:5173`, connecté au projet Supabase distant via les clés de ton `.env`.
 
#### Option B — Stack complète en local avec Docker (recommandé pour toucher au schéma de la base, migrations)
 
Cette option lance une copie complète de Supabase (Postgres, Auth, Storage, Studio...) sur ta machine via Docker, pour développer et tester sans jamais toucher aux vraies données du CI-EPT.
 
**1. Démarre le stack Supabase local :**
 
```bash
npx supabase start
```
 
La première fois, ça télécharge les images Docker nécessaires — patiente quelques minutes. À la fin, la commande affiche une `API URL` et une `anon key` **locales**.
 
**2. Crée un fichier `.env.local`** (dans .gitignore => ignoré par Git) avec ces valeurs locales :
 
```
VITE_SUPABASE_URL=http://127.0.0.1:54321
VITE_SUPABASE_ANON_KEY=<anon key affichée par supabase start>
```
 
Vite charge `.env.local` en priorité sur `.env`, donc `npm run dev` pointera automatiquement vers le Supabase local tant que ce fichier existe.
 
**3. Ouvre Supabase Studio en local** sur `http://127.0.0.1:54323` pour explorer/modifier la base, exactement comme sur le dashboard distant.
 
**4. Pour arrêter le stack local :**
 
```bash
npx supabase stop
```
 
**5. (Alternative) Lancer aussi le frontend dans Docker**, avec le stack Supabase local :
 
```bash
docker compose up --build
```
 
L'app est alors accessible sur `http://localhost:8080`, entièrement conteneurisée.
 
> 💡 Le dossier `supabase/migrations/` versionne le schéma de la base de données. Si tu modifies des tables, génère la migration correspondante avec `npx supabase db diff -f nom_du_changement` et commite-la — ça garantit que toute l'équipe reste synchronisée sur le même schéma.
 
---

## 📁 Structure du projet


```
ci-ept-app/
├── src/
│   ├── components/        # Composants réutilisables
    │   ├── common/        # Boutons, inputs, cartes réutilisables partout
    │   └── layout/         # Header, bottom navigation, sidebar
│   pages/              # Pages de l'application
    │   ├── auth/            # Connexion, inscription, mot de passe oublié
    │   ├── accueil/    # 
    │   ├── cours/            # Cours islamiques (audio)
    │   └── bibliotheque/  # 
│   ├── lib/             # Client Supabase et utilitaires
│   ├── hooks/           # Hooks React personnalisés
│   ├── services/        # Appels Supabase par domaine
│   ├── types/            # Types TypeScript
│   └── context/          # Contextes React (ex: AuthContext)
├── supabase/
│   ├── config.toml       # Configuration du stack Supabase local
│   └── migrations/      # Historique versionné du schéma de la base
├── Dockerfile              # Build de l'image du frontend
├── docker-compose.yml   # Orchestration du frontend conteneurisé
├── nginx.conf             # Config Nginx (routing côté client)
├── .dockerignore
├── .env.example          # Modèle des variables d'environnement
├── .env                   # Variables locales — Supabase distant (non commité)
├── .env.local             # Variables locales — Supabase Docker (non commité)
└── package.json
```


---

## 🤝 Contribuer

Ce projet est développé par et pour la communauté du CI-EPT. Si tu rejoins l'équipe de développement :

1. Récupère les accès Supabase auprès du responsable technique du projet
2. Crée une branche pour ta fonctionnalité (`git checkout -b feature/nom-de-la-fonctionnalite`)
3. Fais des commits clairs et réguliers
4. Ouvre une pull request pour revue avant de fusionner sur `main`


---

##  Licence

Projet interne au Comité Islamique de l'École Polytechnique de Thiès (CI-EPT).