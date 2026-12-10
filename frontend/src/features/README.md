# Modules fonctionnels

Un dossier par domaine métier, indépendant des autres :

```
features/<module>/
├── api.ts          # appels Supabase du module (seul endroit qui parle à la base)
├── hooks.ts        # hooks React du module (chargement, mutations)
├── components/     # composants propres au module
└── pages/          # écrans du module (branchés dans src/app/)
```

Modules prévus : `auth`, `accueil`, `cours`, `bibliotheque`, `mediatheque`, `archives`,
`boutique`, `paiements`, `planning`, `profil`, `administration`.

Règles :

* un module n'importe jamais les fichiers internes d'un autre module ; ce qui est partagé va dans `src/shared/` ;
* les types de la base viennent de `src/types/database.ts` (généré, ne pas modifier à la main) ;
* les droits sont vérifiés par la base (RLS) : l'interface peut masquer un bouton, mais ne protège rien.
