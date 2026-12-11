# Déploiement — environnements CI-EPT

## Les trois environnements

| Environnement | Branche | Site | Base Supabase | Données |
|---|---|---|---|---|
| **Développement** | toutes | ta machine, `npm run dev` (http://localhost:5173) | locale, dans Docker (`npm run db:start`) | démo (`backend/supabase/seed.sql`) |
| **Préproduction** | `develop` (et toute branche autre que `main`) | Vercel, déploiement *Preview* | `uvzldkzrzqxvkrnubraf` | de test |
| **Production** | `main` | Vercel, déploiement *Production* | `pzjycswyqfolrcbknqjj` | réelles |

Le code passe toujours dans cet ordre : développement → `develop` (préproduction) → `main` (production).

À chaque push sur `develop` ou `main` :

1. **GitHub Actions** (`.github/workflows/ci.yml`) vérifie le frontend et les tests SQL, puis, si tout passe, envoie les nouvelles migrations sur le projet Supabase de la branche (`supabase db push`).
2. **Vercel** construit le site avec les variables de l'environnement correspondant.

Les données de démo ne sont jamais envoyées en ligne.

## Supabase (projets en ligne)

- Région : West EU (Paris).
- Un mot de passe de base **différent** par projet, rangé dans un gestionnaire de mots de passe.
- Clés à utiliser côté application : uniquement la clé **publishable** (`sb_publishable_…`) ou **anon**. La clé **secrète** (`sb_secret_…`, ou `service_role`) ne sort jamais du serveur : ni dans le code, ni dans Vercel, ni dans une conversation. Si elle fuite, la révoquer dans *Project Settings → API Keys*.
- *Authentication → URL Configuration* :
  - **Site URL** : l'adresse Vercel de l'environnement (production : `https://<projet>.vercel.app` ; préproduction : `https://<projet>-git-develop-<compte>.vercel.app`) ;
  - **Redirect URLs** : la même adresse.
- *Authentication → SMTP* : l'envoi d'emails intégré est limité à quelques emails par heure ; configurer un service d'envoi (Brevo, Resend…) avant l'ouverture de la production aux membres.
- Plan Free : un projet inactif pendant une semaine est mis en pause (réactivation depuis le tableau de bord). Prévoir le plan Pro pour la production.

## Vercel (site)

Un **seul** projet Vercel suit les deux branches.

1. *Add New → Project* → importer le dépôt `ci-ept-app`.
2. **Root Directory** : `frontend` (Vite est détecté ; build `npm run build`, sortie `dist`).
3. *Settings → Git* → **Production Branch** : `main`.
4. *Settings → Environment Variables* (mêmes noms, une valeur par environnement ; *Development* décoché) :

   | Variable | Production | Preview |
   |---|---|---|
   | `VITE_SUPABASE_URL` | `https://pzjycswyqfolrcbknqjj.supabase.co` | `https://uvzldkzrzqxvkrnubraf.supabase.co` |
   | `VITE_SUPABASE_ANON_KEY` | clé publishable production | clé publishable préproduction |

   Une variable modifiée n'est prise en compte qu'au build suivant (*Deployments → Redeploy*).
5. *Settings → Deployment Protection* : par défaut, la préproduction n'est accessible qu'avec un compte Vercel ; désactiver la protection si des testeurs doivent y accéder.

`frontend/vercel.json` renvoie toutes les routes vers `index.html` (sinon, recharger `/cours` donne une erreur 404).

## GitHub (migrations automatiques)

*Settings → Environments* : créer `preproduction` et `production`, puis dans chacun :

| Type | Nom | Valeur |
|---|---|---|
| Variable | `SUPABASE_PROJECT_REF` | `uvzldkzrzqxvkrnubraf` (préproduction) / `pzjycswyqfolrcbknqjj` (production) |
| Secret | `SUPABASE_DB_PASSWORD` | mot de passe de la base du projet |
| Secret | `SUPABASE_ACCESS_TOKEN` | jeton personnel Supabase (*Account → Access Tokens*) |

Conseillé pour `production` : activer **Required reviewers**, pour qu'une migration de production attende une validation manuelle.

Tant que ces réglages manquent, le job `migrations` échoue avec un message qui indique la valeur absente.

## Créer le premier administrateur (sur un projet en ligne)

Tant que l'application n'a pas d'écran d'inscription, le compte se crée par l'API d'inscription. Le bouton *Add user* du tableau de bord ne convient pas : il ne transmet pas le prénom, le nom et le genre, obligatoires pour créer le profil.

1. Saisir le mot de passe du futur compte (il ne s'affiche pas et ne reste pas dans l'historique) :

   ```bash
   read -s -p "Mot de passe du compte : " MDP; echo
   ```

2. S'inscrire, avec l'adresse du projet et sa clé **publishable** :

   ```bash
   curl -s https://<ref>.supabase.co/auth/v1/signup \
     -H "apikey: <CLE_PUBLISHABLE>" \
     -H "Content-Type: application/json" \
     -d "{\"email\":\"ton-email@exemple.com\",\"password\":\"$MDP\",\"data\":{\"prenom\":\"Prénom\",\"nom\":\"Nom\",\"genre\":\"HOMME\"}}"
   ```

3. Dans *SQL Editor* (rôle **postgres** sélectionné en haut à droite) :

   ```sql
   -- si l'email de confirmation n'arrive pas
   update auth.users set email_confirmed_at = now()
   where lower(email) = lower(trim('ton-email@exemple.com'));

   update public.profil set role = 'AMIR'
   where lower(email) = lower(trim('ton-email@exemple.com'))
   returning prenom, nom, email, role;
   ```

   La ligne renvoyée doit afficher `AMIR`. Si le résultat est vide, l'email ne correspond pas : vérifier avec `select email, role from public.profil;`.

L'Amir nomme ensuite les présidents de commission et gère les rôles depuis l'application.

## Envoyer les migrations à la main (dépannage)

Normalement inutile (GitHub Actions s'en charge). Depuis `backend/` :

```bash
npx supabase link --project-ref <ref>
npm run db:push
```

`link` reste actif sur le dernier projet choisi : vérifier la ref avant chaque `db:push`.
