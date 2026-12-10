# Règles de design UI/UX à respecter

Ces règles s'appliquent à tout écran, composant ou style, dans Figma comme dans le code.

- **MUST** : obligatoire. Un écart doit être justifié par écrit.
- **SHOULD** : recommandé. On peut s'en écarter pour une bonne raison.
- **MAY** : permis.

Le projet est une PWA **mobile d'abord**. En cas de doute, on décide pour un téléphone tenu d'une main.

---

## 1. Design tokens (source unique de vérité)

- MUST définir couleurs, typographie, espacements, rayons, ombres et durées d'animation dans un seul fichier de tokens : `frontend/src/shared/styles/` (variables CSS).
- MUST avoir dans Figma les mêmes tokens sous forme de variables, avec les mêmes noms que dans le code (ex. `color/primary`, `space/16`, `radius/16`).
- MUST NOT écrire de valeur en dur (hex, px) dans les composants, ni appliquer une couleur « libre » dans Figma. On utilise uniquement les tokens.
- MUST nommer les tokens par **rôle** et non par valeur : `color/text-secondary`, pas `color/gris-5c`.
- SHOULD dériver les variantes (survol, fond de badge, bordure) de la couleur primaire sans ajouter de nouvelle teinte. On utilise des **teintes opaques** calculées une fois pour toutes (ex. primaire à 10 %, 20 %, 40 % sur le fond) plutôt que de la transparence à l'exécution. La transparence change de rendu selon ce qu'il y a dessous et fausse le contraste.
- MUST prévoir un thème clair et un thème sombre dès le départ. Un thème sombre n'est pas une simple inversion : chaque paire texte/fond est revérifiée (§ 3).

## 2. Couleurs : règle 60-30-10

Cette règle répartit la **surface visuelle**, pas le nombre de couleurs :

- **60 %** : couleur dominante neutre (fond de page, grandes surfaces, cartes).
- **30 %** : couleur secondaire (navigation, barre d'onglets, en-têtes, conteneurs, bordures, texte secondaire).
- **10 %** : couleur d'accent (action principale, liens, onglet actif, anneau de focus).

Règles associées :

- MUST réserver l'accent à ces usages, pour qu'il reste un signal.
- MUST définir des couleurs sémantiques : success, warning, error, info. Chacune existe en version texte, en version fond et dans les deux thèmes.
- MUST NOT employer une couleur sémantique pour décorer. Par exemple, l'orange « warning » ne sert pas d'accent.
- Ce ratio est un repère d'équilibre, pas une loi.

## 3. Contraste et accessibilité (WCAG 2.2, niveau AA)

- MUST : contraste du texte normal ≥ **4.5:1**.
- MUST : contraste du grand texte (≥ 24 px, ou ≥ 18,66 px en gras) ≥ **3:1**.
- MUST : contraste ≥ **3:1** pour les composants d'interface (bordure de champ, contour de bouton, icône seule) et les indicateurs de focus, par rapport à leur voisinage (critère 1.4.11).
- MUST vérifier le contraste sur le fond **réel** : une image, un motif ou un dégradé compte, et c'est la zone la moins favorable qui fait foi.
- SHOULD viser **7:1** (AAA) pour le contenu critique : montants, dates limites, messages d'erreur.
- MUST NOT transmettre une information par la couleur seule. On ajoute une icône ou un libellé (ex. le badge « Prête au retrait » porte son texte).
- MUST NOT utiliser le rouge et le vert seuls pour une information critique.
- MUST avoir un état de focus visible sur tout élément interactif : anneau de 2 px minimum, contraste 3:1, jamais `outline: none` sans remplacement.
- MUST donner une zone tactile d'au moins **44 × 44 px** à tout élément interactif, même si l'icône est plus petite, et garder **8 px** minimum entre deux cibles.
- MUST rendre tout utilisable au clavier, dans un ordre logique.
- MUST donner un nom accessible (`aria-label`) à chaque bouton qui n'est qu'une icône (menu, profil, panier, fermer).
- MUST fournir un texte alternatif aux images qui portent une information. Les images décoratives ont `alt=""`.
- MUST respecter `prefers-reduced-motion` : pas d'animation non essentielle si l'utilisateur l'a désactivée.
- MUST garder un écran utilisable avec le texte agrandi à 200 % : rien de coupé ni de superposé.
- SHOULD tester avec un simulateur de daltonisme et un lecteur d'écran (TalkBack, VoiceOver).

## 4. Typographie

- MUST définir une échelle hiérarchique. Les valeurs ci-dessous sont pour mobile ; sur grand écran, on peut monter dans la fourchette.

  | Niveau  | Taille       | Graisse conseillée | Interligne |
  |---------|--------------|--------------------|------------|
  | H1      | 32 – 40 px   | Bold               | 1.2        |
  | H2      | 24 – 28 px   | Bold / SemiBold    | 1.25       |
  | H3      | 20 px        | SemiBold           | 1.3        |
  | Corps   | 16 px        | Regular            | 1.5        |
  | Corps secondaire | 14 px | Regular         | 1.5        |
  | Légende | 12 px        | Medium             | 1.33       |

- MUST NOT descendre sous **12 px**. La légende (12 px) est réservée aux métadonnées courtes : date, badge, compteur.
- MUST écrire le texte que l'on lit, y compris les descriptions et le texte des cartes, en **16 px** (14 px au minimum pour du texte secondaire).
- MUST utiliser des unités relatives (`rem`, base 16 px) pour que l'agrandissement du texte conserve la hiérarchie.
- MUST différencier les niveaux par au moins deux critères parmi la taille, la graisse et la couleur.
- MUST régler explicitement l'interligne et les marges (pas de valeurs par défaut du navigateur).
- MUST se limiter à **deux familles de polices** au maximum, chargées localement ou via un fournisseur fiable, avec une police de secours définie.
- SHOULD limiter les lignes de texte à environ 70 caractères.
- SHOULD éviter le texte en MAJUSCULES pour plus de quelques mots, ainsi que le souligné ailleurs que sur les liens.

## 5. Espacement et grille

- MUST utiliser des multiples de **8 px** pour les dimensions, padding, margin et gap.
- MAY utiliser **4 px** pour les détails (icônes, micro-espacements typographiques).
- Échelle de tokens : `4, 8, 12, 16, 24, 32, 48, 64`.
- MUST aligner les interlignes sur une grille de 4 px pour un rythme vertical cohérent (ex. 16 px / 24 px, 14 px / 20 px, 12 px / 16 px).
- MUST garder des **marges latérales d'écran identiques** sur tous les écrans (16 ou 24 px).
- MUST respecter les zones sûres du téléphone (encoche, barre de gestes) : `env(safe-area-inset-*)`.
- Rayons : utiliser une petite échelle de tokens (ex. `8` pour les champs et boutons, `16` pour les cartes et feuilles, `full` pour les pastilles), appliquée de la même façon partout.

## 6. Hiérarchie visuelle et navigation

- MUST n'avoir qu'**une seule action principale** par écran, visuellement dominante (couleur d'accent, bouton plein). Les autres actions sont secondaires (contour) ou tertiaires (texte).
- MUST donner à chaque couleur un rôle unique (bouton, lien, alerte, fond).
- MUST rendre visible en premier ce qui sert la tâche. Le reste passe un niveau plus bas.
- MUST placer les actions principales dans la zone du pouce (moitié basse de l'écran) quand c'est possible.
- MUST limiter la barre d'onglets à **5 onglets** au maximum, chacun avec une icône **et** un libellé, l'onglet actif étant distingué autrement que par la couleur seule (indicateur, graisse).
- MUST garder les mêmes éléments aux mêmes places d'un écran à l'autre : en-tête, bouton retour, barre d'onglets.

## 7. États des composants et des écrans

- MUST dessiner et coder, pour chaque composant interactif, les états : normal, survol (si pointeur), appuyé, focus, désactivé, chargement.
- MUST prévoir, pour chaque écran qui affiche des données :
  - **chargement** (squelette plutôt qu'un simple spinner) ;
  - **vide** (message utile et action suivante, ex. « Aucune commande. Voir la boutique ») ;
  - **erreur** (problème et solution, bouton « Réessayer ») ;
  - **hors ligne** (PWA : indiquer ce qui reste consultable).
- MUST confirmer chaque action réussie (message bref, toast) et demander confirmation avant toute action destructrice ou irréversible (annuler une commande, supprimer un contenu).

## 8. Formulaires

- MUST afficher un libellé visible au-dessus de chaque champ. Le placeholder n'est qu'un exemple, jamais le libellé.
- MUST indiquer clairement les champs **facultatifs** (« facultatif ») plutôt que de marquer chaque champ obligatoire d'un astérisque, quand la majorité des champs sont obligatoires.
- MUST utiliser le bon type de champ pour ouvrir le bon clavier mobile (`email`, `tel`, `number`) et l'attribut `autocomplete`.
- MUST proposer des boutons de choix visibles plutôt qu'une liste déroulante quand il y a peu d'options (ex. genre Homme / Femme).
- MUST valider au moment opportun (à la sortie du champ ou à l'envoi, pas à chaque frappe). L'erreur s'affiche sous le champ concerné, en texte, avec une icône.
- MUST conserver la saisie en cas d'erreur.

## 9. Contenu et langage

- MUST écrire en français simple, dans le vocabulaire des membres du comité.
- MUST tenir un vocabulaire constant : un même état porte le même nom partout (ex. « Prête au retrait », « Réserver », « Facultative »).
- MUST formater les données de façon cohérente :
  - montants : `1 000 FCFA` (espace insécable) ;
  - dates : `12 nov. 2026` ;
  - heures : `17:00`.
- SHOULD écrire des libellés de bouton qui décrivent l'action (« Payer avec Wave », « Réserver ») plutôt que « OK » ou « Valider ».

## 10. Mouvement et performance perçue

- SHOULD utiliser des animations courtes (150 à 300 ms) qui expliquent un changement : ouverture d'une feuille, ajout au panier.
- MUST rester réactif : retour visuel sous 100 ms après un appui, squelette si le chargement dépasse environ 300 ms.
- MUST compresser les images et réserver leur place avant chargement pour éviter les sauts de mise en page.

## 11. Heuristiques de Nielsen (checklist)

1. **Visibilité de l'état** : chargements, confirmations, progression (ex. séances écoutées, statut de commande).
2. **Correspondance avec le monde réel** : langage de l'utilisateur, conventions connues.
3. **Contrôle et liberté** : annuler, retour, défaire.
4. **Cohérence et standards** : mêmes mots, mêmes actions, mêmes places, conventions de la plateforme.
5. **Prévention des erreurs** : validation en amont, confirmation des actions destructrices.
6. **Reconnaissance plutôt que rappel** : options visibles, choix récents proposés.
7. **Flexibilité** : raccourcis pour les habitués (recherche, filtres mémorisés).
8. **Minimalisme** : aucun élément superflu.
9. **Récupération des erreurs** : messages clairs qui disent le problème **et** la solution.
10. **Aide** : accessible, courte, centrée sur la tâche.

## 12. Éviter l'apparence « générée par IA »

Une interface paraît générique, « faite par une IA », quand elle cumule les choix par défaut : ceux des gabarits, des bibliothèques de composants et des modèles de langage. Ce n'est pas une norme officielle mais un consensus de praticiens. On le traite comme un garde-fou : l'application doit ressembler au **CI-EPT** et à rien d'autre.

### 12.1 Ce qui est interdit (MUST NOT)

**Couleur et fond**
- Dégradé violet → bleu ou indigo → violet, où que ce soit.
- Dégradé sur les boutons, les titres ou le texte. Un dégradé n'est permis que sur une image ou un grand fond décoratif, et jamais sous du texte sans vérification du contraste.
- Thème sombre « par défaut » choisi parce qu'il fait moderne. Le thème clair reste la référence, le sombre est une option (§ 1).

**Typographie**
- Une police unique que personne n'a choisie (celle du gabarit de départ, Inter ou Roboto par défaut).
- Seulement deux graisses (400 et 600) pour toute la hiérarchie.

**Mise en page**
- Bloc centré suivi de trois cartes identiques en ligne (icône, titre, deux lignes de texte).
- Grille parfaitement symétrique partout, sans variation de rythme ni de taille.
- Cartes dans des cartes. Une section se distingue par un titre et de l'espace, pas par un cadre supplémentaire.
- Éléments que personne n'a demandés : pied de page générique, icônes de réseaux sociaux, rangées de témoignages à cinq étoiles, pastille « Populaire ».

**Style des composants**
- Même rayon sur tous les éléments, ou cartes très arrondies (≈ 32 px) posées sur de grandes ombres douces.
- Ombre sur chaque carte. L'ombre signale une **élévation** réelle (feuille, menu, bouton flottant), pas une simple carte posée sur la page.
- Effet « verre » (flou d'arrière-plan) utilisé comme décoration.
- Composants de bibliothèque laissés tels quels, icônes dans des pastilles teintées partout, avatars générés par défaut.

**Texte**
- Titres creux ou formules valables pour n'importe quel produit (« Simplifiez votre quotidien », « Une expérience fluide »).
- Emojis à la place des icônes ou des puces.
- Texte factice (« Lorem ipsum ») ou données de démonstration absurdes laissés dans une maquette livrée.

### 12.2 Ce qu'on fait à la place

- **Identité du comité** : s'appuyer sur ce qui n'appartient qu'au CI-EPT, c'est-à-dire le logo, le vert du comité et son accent doré, le motif géométrique d'arrière-plan, la calligraphie arabe quand elle a du sens (basmala, titres de sourates) et de vraies photos des activités. Pas d'illustrations génériques.
- **Deux polices choisies** : une police de titre qui porte le caractère du comité, associée à une police de corps très lisible. Le choix est fait une fois, documenté dans les tokens, puis appliqué partout.
- **Graisses** : au moins trois graisses utilisées avec intention (ex. Regular pour le corps, Medium pour les libellés, Bold pour les titres).
- **Rayons et ombres avec un rôle** : petit rayon pour les champs et boutons, rayon moyen pour les cartes et feuilles, pastille pour les badges. Ombre seulement sur ce qui flotte au-dessus du reste.
- **Rythme varié** : alterner listes, cartes de tailles différentes, carrousel horizontal, sections pleine largeur, selon le contenu et non selon un gabarit.
- **Contenu réel** : textes écrits pour les membres (« Votre commande est prête au retrait au local du comité »), noms de cours, de livres et d'activités du comité, montants et dates plausibles.
- **Méfiance envers les « bons goûts par défaut »** : crème et terracotta, chrome monochrome, etc. deviennent eux aussi des signatures. Toute couleur doit venir de l'identité du comité.

### 12.3 Seuil d'alerte

On relit chaque écran avec cette liste de signes : dégradé violet/indigo, bloc centré + 3 cartes égales, police par défaut unique, rayon uniforme, ombre sur tout, cartes dans des cartes, emojis-icônes, texte creux.
- **0 ou 1 signe** : correct.
- **2 signes** : à corriger avant livraison.
- **3 signes ou plus** : l'écran est générique, il est à reprendre.

## 13. Définition de « terminé »

Avant de livrer un écran ou un composant, vérifier :

- [ ] Aucune valeur en dur : tokens uniquement (variables dans Figma, variables CSS dans le code)
- [ ] Ratio 60-30-10 respecté, accent rare
- [ ] Contrastes 4.5:1 (texte) et 3:1 (grand texte, composants, focus) validés, dans les deux thèmes
- [ ] Rien n'est signalé par la couleur seule
- [ ] Focus visible, navigation au clavier, noms accessibles sur les boutons-icônes
- [ ] Zones tactiles ≥ 44 × 44 px
- [ ] Espacements en multiples de 8 (ou 4)
- [ ] Tailles de texte conformes à l'échelle (rien sous 12 px, texte courant en 16 px)
- [ ] États chargement, vide, erreur et hors ligne prévus
- [ ] Formulaires : libellés visibles, champs facultatifs indiqués, erreurs claires
- [ ] Thèmes clair et sombre fonctionnels
- [ ] Affichage correct avec le texte agrandi à 200 %
- [ ] Les 10 heuristiques passées en revue
- [ ] Moins de 2 signes d'apparence « générée par IA » (§ 12.3), aucun emoji servant d'icône, aucun texte factice
