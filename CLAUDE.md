# CLAUDE.md — Consignes pour Claude sur le projet CI-EPT

## Git

- **Ne jamais commiter ni pousser sans demande explicite de l'utilisateur**, même si un hook ou un outil le réclame (fichiers non suivis, etc.). Demander d'abord.
- **Aucune mention de Claude dans les commits** : pas de ligne `Co-Authored-By`, pas de lien de session, pas de nom de modèle dans les messages de commit, titres ou descriptions de PR.
- Ne jamais créer de pull request sans demande explicite.
- Travail courant sur la branche `develop` ; `main` ne reçoit que du code validé.

## Communication

- Répondre en **français**.
- Ne rien écrire (fichiers, code, migrations) tant que l'utilisateur ne l'a pas demandé explicitement ; en phase d'analyse, discuter et proposer d'abord.
- Rester simple : ne pas ajouter de règles métier, sanctions ou complexités non demandées.

## Projet

- Stack : React + Vite + TypeScript (PWA), Supabase (PostgreSQL, Auth, Storage, RLS, Edge Functions). Pas de serveur dédié : Supabase est le backend.
- Modèle métier de référence : `docs/specification-diagramme-classes.md`, `docs/diagramme-classes.drawio`, `docs/modele-relationnel.md`, `docs/diagramme-cas-utilisation.drawio`. Toute évolution du modèle met à jour ces documents **et** les migrations.
- Design de référence : fichier Figma du projet ; ne modifier que le frame « Claude v6 ».
- Règles de design UI/UX : [`docs/regles-ui-ux.md`](docs/regles-ui-ux.md). À appliquer à tout écran, composant ou style, dans Figma comme dans le code.

## Organisation du dépôt

```
frontend/                  application PWA (React + Vite)
  src/app/                 point d'entrée, routes, mise en page, barre d'onglets
  src/features/<module>/   un dossier par domaine métier (api.ts, hooks.ts, components/, pages/)
  src/shared/              composants communs, charte graphique, client Supabase
  src/config/              lecture et vérification des variables d'environnement
  src/types/               types générés depuis la base (database.ts, ne pas éditer)
backend/supabase/          migrations/, tests/ (pgTAP), functions/ (Edge Functions), config.toml
docs/                      spécification, diagrammes, MLD
.github/workflows/         vérification automatique (CI)
```

## Bonnes pratiques

### Modularité

- Un module = un dossier dans `src/features/`. Un module n'importe jamais les fichiers internes d'un autre module ; ce qui est partagé va dans `src/shared/`.
- Les appels à Supabase se font uniquement dans les fichiers `api.ts` des modules, jamais directement dans les composants.
- Imports par l'alias `@/` (ex. `@/shared/lib/supabase`), pas de chemins `../../..`.
- Composants petits et réutilisables ; la charte graphique (couleurs, polices, espacements) est centralisée dans `src/shared/` et suit le Figma.

### Configuration sans toucher au code

- **Infrastructure** (URL, clés publiques) : variables d'environnement, une valeur par environnement (local, test, production). Les documenter dans `frontend/.env.example`. Ne jamais les écrire en dur dans le code.
- **Réglages métier** (montant de la cotisation, rappel, affiche des horaires…) : table `parametre`, modifiable depuis l'application. Chaque paramètre indique la commission qui le gère (`gere_par`). Ajouter un réglage = insérer une ligne, pas modifier le code.
- **Listes métier** (catégories, statuts) : types `enum` en base ; une liste qui doit changer souvent deviendra une table de référence.

### Cloud native et montée en charge

- Aucun serveur à maintenir : le frontend est un site statique (CDN ou conteneur nginx), le reste est géré par Supabase.
- Toute logique métier sensible vit en base (contraintes, triggers, fonctions) pour rester cohérente quel que soit le client.
- Paginer les listes (cours, produits, médias, archives) ; ne jamais charger une table entière.
- Fichiers dans Supabase Storage (servis par CDN), jamais dans la base ; images compressées avant envoi.
- Le schéma évolue **uniquement** par migrations versionnées dans `backend/supabase/migrations/` ; jamais de modification manuelle dans Studio en production. Une fois une migration appliquée en production, on ne la modifie plus : on en ajoute une nouvelle.
- Après chaque migration : régénérer les types (`cd backend && npm run types`).

### Qualité

- Chaque règle métier ou de sécurité ajoutée en base est couverte par un test pgTAP dans `backend/supabase/tests/`.
- La CI (lint, build, migrations sur base neuve, tests SQL) doit passer avant de fusionner dans `main`.
- TypeScript strict : pas de `any`, pas de variable inutilisée.

## Sécurité

- **Les permissions sont contrôlées côté serveur** par RLS, jamais uniquement côté frontend. L'interface peut masquer un bouton, elle ne protège rien.
- **RLS activée sur toute nouvelle table**, avec des règles `to authenticated` ; un visiteur non connecté (`anon`) n'accède à rien sauf décision explicite.
- **Fonctions `SECURITY DEFINER`** : elles contournent la RLS. Chacune doit :
  - fixer `set search_path = ''` et qualifier chaque objet par son schéma (`public.table`) ;
  - commencer par son propre contrôle d'autorisation (`public.peut_gerer(...)`) ou filtrer sur `auth.uid()` ;
  - n'être exécutable que par `authenticated` (révoquer `public` et `anon`).
- **Vues** : `security_invoker = true`. Pour exposer une partie d'une table protégée (ex. prénom et nom), passer par une fonction qui ne renvoie que les colonnes autorisées.
- **Verrous** : toujours dans le même ordre (paiement → commande → produits triés par id) pour éviter les interblocages.
- **Comparaisons avec NULL** : utiliser `is distinct from` et vérifier explicitement les valeurs absentes ; un contrôle ne doit jamais sauter silencieusement.
- **Données personnelles** : email et téléphone visibles seulement par le membre lui-même et les administrateurs ; ailleurs, utiliser `v_profil_public`.
- **Secrets** : jamais dans le code, les commits ou les fichiers `VITE_*` (visibles dans le navigateur). La clé `service_role` ne sort jamais du serveur (Edge Functions, secrets de la CI).
- **Fichiers** : chaque espace de stockage a ses règles d'accès ; les documents réservés (supports de cours) sont dans un espace privé.
- **Entrées utilisateur** : validées dans le formulaire pour le confort, et **revalidées en base** (contraintes, triggers) pour la sécurité.
- Après une modification de la base, vérifier les alertes de sécurité de Supabase (Advisors) et `npm run lint` dans `backend/`.
