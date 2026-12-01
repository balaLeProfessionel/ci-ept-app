# CLAUDE.md — Consignes pour Claude sur le projet CI-EPT

## Git

- **Ne jamais commiter ni pousser sans demande explicite de l'utilisateur**, même si un hook ou un outil le réclame (fichiers non suivis, etc.). Demander d'abord.
- **Aucune mention de Claude dans les commits** : pas de ligne `Co-Authored-By`, pas de lien de session, pas de nom de modèle dans les messages de commit, titres ou descriptions de PR.
- Ne jamais créer de pull request sans demande explicite.

## Communication

- Répondre en **français**.
- Ne rien écrire (fichiers, code, migrations) tant que l'utilisateur ne l'a pas demandé explicitement ; en phase d'analyse, discuter et proposer d'abord.
- Rester simple : ne pas ajouter de règles métier, sanctions ou complexités non demandées.

## Projet

- Stack : React + Vite + TypeScript (PWA), Supabase (PostgreSQL, Auth, Storage, RLS). Pas de backend dédié.
- Modèle métier de référence : `docs/specification-diagramme-classes.md` et `docs/diagramme-classes.drawio`.
- Permissions contrôlées côté serveur par des règles RLS, jamais uniquement côté frontend.
- Schéma de la base versionné dans `supabase/migrations/`.
