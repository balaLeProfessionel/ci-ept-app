-- =============================================================================
-- CI-EPT — Migration 3/5 : règles d'accès (Row Level Security)
-- Référence : docs/specification-diagramme-classes.md (§2, permissions)
--
-- Principes :
--   * toutes les règles concernent les utilisateurs connectés (rôle "authenticated") ;
--     un visiteur non connecté n'accède à aucune table ;
--   * les actions sensibles (valider un paiement, un emprunt, une commande…) ne passent
--     pas par des UPDATE directs mais par les fonctions de la migration 2.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Activation de RLS sur toutes les tables
-- -----------------------------------------------------------------------------
alter table public.profil              enable row level security;
alter table public.commission          enable row level security;
alter table public.adhesion            enable row level security;
alter table public.cours               enable row level security;
alter table public.seance              enable row level security;
alter table public.inscription_cours   enable row level security;
alter table public.annonce_cours       enable row level security;
alter table public.support_cours       enable row level security;
alter table public.suivi_seance        enable row level security;
alter table public.dossier             enable row level security;
alter table public.photo               enable row level security;
alter table public.evenement           enable row level security;
alter table public.participation       enable row level security;
alter table public.livre               enable row level security;
alter table public.emprunt             enable row level security;
alter table public.contenu_mediatheque enable row level security;
alter table public.publication         enable row level security;
alter table public.produit             enable row level security;
alter table public.commande            enable row level security;
alter table public.ligne_commande      enable row level security;
alter table public.paiement            enable row level security;
alter table public.tache               enable row level security;
alter table public.affectation         enable row level security;
alter table public.abonnement_push     enable row level security;
alter table public.parametre           enable row level security;

-- -----------------------------------------------------------------------------
-- Profil : le membre lui-même et les administrateurs (les autres passent par v_profil_public)
-- -----------------------------------------------------------------------------
create policy profil_lecture on public.profil for select to authenticated
  using (id = (select auth.uid()) or public.est_admin());
create policy profil_modification on public.profil for update to authenticated
  using (id = (select auth.uid()) or public.est_admin_global())
  with check (id = (select auth.uid()) or public.est_admin_global());
-- pas d'INSERT (trigger à l'inscription) ni de DELETE (suppression du compte Auth)

-- -----------------------------------------------------------------------------
-- Commissions et adhésions
-- -----------------------------------------------------------------------------
create policy commission_lecture on public.commission for select to authenticated
  using (true);
create policy commission_ajout on public.commission for insert to authenticated
  with check (public.est_admin_global());
create policy commission_modification on public.commission for update to authenticated
  using (public.est_admin_global()) with check (public.est_admin_global());
create policy commission_suppression on public.commission for delete to authenticated
  using (public.est_admin_global());

create policy adhesion_lecture on public.adhesion for select to authenticated
  using (true);
create policy adhesion_ajout on public.adhesion for insert to authenticated
  with check (profil_id = (select auth.uid()));
create policy adhesion_suppression on public.adhesion for delete to authenticated
  using (profil_id = (select auth.uid()) or public.est_admin_global() or public.est_president_de(commission_id));

-- -----------------------------------------------------------------------------
-- Cours : visibles selon le genre ; séances et annonces réservées aux inscrits
-- -----------------------------------------------------------------------------
create policy cours_lecture on public.cours for select to authenticated
  using (reserve_a is null or reserve_a = public.genre_courant() or public.peut_gerer('FORMATION'));
create policy cours_ajout on public.cours for insert to authenticated
  with check (public.peut_gerer('FORMATION'));
create policy cours_modification on public.cours for update to authenticated
  using (public.peut_gerer('FORMATION')) with check (public.peut_gerer('FORMATION'));
create policy cours_suppression on public.cours for delete to authenticated
  using (public.peut_gerer('FORMATION'));

create policy seance_lecture on public.seance for select to authenticated
  using (public.est_inscrit(cours_id) or public.peut_gerer('FORMATION'));
create policy seance_ajout on public.seance for insert to authenticated
  with check (public.peut_gerer('FORMATION'));
create policy seance_modification on public.seance for update to authenticated
  using (public.peut_gerer('FORMATION')) with check (public.peut_gerer('FORMATION'));
create policy seance_suppression on public.seance for delete to authenticated
  using (public.peut_gerer('FORMATION'));

create policy inscription_lecture on public.inscription_cours for select to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('FORMATION'));
create policy inscription_ajout on public.inscription_cours for insert to authenticated
  with check (profil_id = (select auth.uid()));
create policy inscription_suppression on public.inscription_cours for delete to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('FORMATION'));

create policy annonce_lecture on public.annonce_cours for select to authenticated
  using (public.est_inscrit(cours_id) or public.peut_gerer('FORMATION'));
create policy annonce_ajout on public.annonce_cours for insert to authenticated
  with check (public.peut_gerer('FORMATION') and auteur_id = (select auth.uid()));
create policy annonce_modification on public.annonce_cours for update to authenticated
  using (public.peut_gerer('FORMATION')) with check (public.peut_gerer('FORMATION'));
create policy annonce_suppression on public.annonce_cours for delete to authenticated
  using (public.peut_gerer('FORMATION'));

-- Supports : comme les séances, réservés aux inscrits
create policy support_lecture on public.support_cours for select to authenticated
  using (public.est_inscrit(cours_id) or public.peut_gerer('FORMATION'));
create policy support_ajout on public.support_cours for insert to authenticated
  with check (public.peut_gerer('FORMATION'));
create policy support_modification on public.support_cours for update to authenticated
  using (public.peut_gerer('FORMATION')) with check (public.peut_gerer('FORMATION'));
create policy support_suppression on public.support_cours for delete to authenticated
  using (public.peut_gerer('FORMATION'));

-- Progression : chacun ne voit et ne coche que la sienne, sur les cours où il est inscrit
create policy suivi_lecture on public.suivi_seance for select to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('FORMATION'));
create policy suivi_ajout on public.suivi_seance for insert to authenticated
  with check (profil_id = (select auth.uid()) and public.est_inscrit_seance(seance_id));
create policy suivi_modification on public.suivi_seance for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()) and public.est_inscrit_seance(seance_id));
create policy suivi_suppression on public.suivi_seance for delete to authenticated
  using (profil_id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Événements et participations
-- -----------------------------------------------------------------------------
create policy evenement_lecture on public.evenement for select to authenticated
  using (true);
create policy evenement_ajout on public.evenement for insert to authenticated
  with check (public.est_admin_global() or public.est_president_de(commission_id));
create policy evenement_modification on public.evenement for update to authenticated
  using (public.est_admin_global() or public.est_president_de(commission_id))
  with check (public.est_admin_global() or public.est_president_de(commission_id));
create policy evenement_suppression on public.evenement for delete to authenticated
  using (public.est_admin_global() or public.est_president_de(commission_id));

create policy participation_lecture on public.participation for select to authenticated
  using (profil_id = (select auth.uid()) or public.est_organisateur(evenement_id));
create policy participation_ajout on public.participation for insert to authenticated
  with check (profil_id = (select auth.uid()));
create policy participation_suppression on public.participation for delete to authenticated
  using (profil_id = (select auth.uid()) or public.est_organisateur(evenement_id));

-- -----------------------------------------------------------------------------
-- Bibliothèque physique (gérée par le président Mosquée)
-- -----------------------------------------------------------------------------
create policy livre_lecture on public.livre for select to authenticated
  using (true);
create policy livre_ajout on public.livre for insert to authenticated
  with check (public.peut_gerer('MOSQUEE'));
create policy livre_modification on public.livre for update to authenticated
  using (public.peut_gerer('MOSQUEE')) with check (public.peut_gerer('MOSQUEE'));
create policy livre_suppression on public.livre for delete to authenticated
  using (public.peut_gerer('MOSQUEE'));

-- Un membre voit ses emprunts et peut faire une demande ; le reste passe par les fonctions
create policy emprunt_lecture on public.emprunt for select to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('MOSQUEE'));
create policy emprunt_demande on public.emprunt for insert to authenticated
  with check (
    profil_id = (select auth.uid())
    and statut = 'DEMANDE'
    and valide_par is null
    and date_emprunt is null
    and date_retour_prevue is null
    and date_retour_effective is null
  );

-- -----------------------------------------------------------------------------
-- Archives : dossiers et photos (gérés par les administrateurs)
-- -----------------------------------------------------------------------------
create policy dossier_lecture on public.dossier for select to authenticated
  using (true);
create policy dossier_ajout on public.dossier for insert to authenticated
  with check (public.est_admin() and cree_par = (select auth.uid()));
create policy dossier_modification on public.dossier for update to authenticated
  using (public.est_admin()) with check (public.est_admin());
create policy dossier_suppression on public.dossier for delete to authenticated
  using (public.est_admin());

create policy photo_lecture on public.photo for select to authenticated
  using (true);
create policy photo_ajout on public.photo for insert to authenticated
  with check (public.est_admin() and ajoute_par = (select auth.uid()));
create policy photo_modification on public.photo for update to authenticated
  using (public.est_admin()) with check (public.est_admin());
create policy photo_suppression on public.photo for delete to authenticated
  using (public.est_admin());

-- -----------------------------------------------------------------------------
-- Médiathèque et publications
-- -----------------------------------------------------------------------------
create policy mediatheque_lecture on public.contenu_mediatheque for select to authenticated
  using (true);
create policy mediatheque_ajout on public.contenu_mediatheque for insert to authenticated
  with check (public.est_admin() and ajoute_par = (select auth.uid()));
create policy mediatheque_modification on public.contenu_mediatheque for update to authenticated
  using (public.est_admin_global() or (public.est_admin() and ajoute_par = (select auth.uid())))
  with check (public.est_admin_global() or (public.est_admin() and ajoute_par = (select auth.uid())));
create policy mediatheque_suppression on public.contenu_mediatheque for delete to authenticated
  using (public.est_admin_global() or (public.est_admin() and ajoute_par = (select auth.uid())));

create policy publication_lecture on public.publication for select to authenticated
  using (true);
create policy publication_ajout on public.publication for insert to authenticated
  with check (
    auteur_id = (select auth.uid())
    and (public.est_admin_global() or (commission_id is not null and public.est_president_de(commission_id)))
  );
create policy publication_modification on public.publication for update to authenticated
  using (public.est_admin_global() or (commission_id is not null and public.est_president_de(commission_id)))
  with check (public.est_admin_global() or (commission_id is not null and public.est_president_de(commission_id)));
create policy publication_suppression on public.publication for delete to authenticated
  using (public.est_admin_global() or (commission_id is not null and public.est_president_de(commission_id)));

-- -----------------------------------------------------------------------------
-- Boutique, commandes et paiements
-- -----------------------------------------------------------------------------
create policy produit_lecture on public.produit for select to authenticated
  using (actif or public.peut_gerer('FINANCE'));
create policy produit_ajout on public.produit for insert to authenticated
  with check (public.peut_gerer('FINANCE'));
create policy produit_modification on public.produit for update to authenticated
  using (public.peut_gerer('FINANCE')) with check (public.peut_gerer('FINANCE'));
create policy produit_suppression on public.produit for delete to authenticated
  using (public.peut_gerer('FINANCE'));

-- Les commandes sont créées par passer_commande() et traitées par les fonctions Finance
create policy commande_lecture on public.commande for select to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('FINANCE'));

create policy ligne_commande_lecture on public.ligne_commande for select to authenticated
  using (
    public.peut_gerer('FINANCE')
    or exists (
      select 1 from public.commande c
      where c.id = commande_id and c.profil_id = (select auth.uid())
    )
  );

-- Le membre déclare ses paiements ; la Finance les valide avec confirmer_paiement() / rejeter_paiement()
create policy paiement_lecture on public.paiement for select to authenticated
  using (profil_id = (select auth.uid()) or public.peut_gerer('FINANCE'));
create policy paiement_declaration on public.paiement for insert to authenticated
  with check (profil_id = (select auth.uid()) and statut = 'EN_ATTENTE' and valide_par is null);

-- -----------------------------------------------------------------------------
-- Planning de la mosquée
-- -----------------------------------------------------------------------------
create policy tache_lecture on public.tache for select to authenticated
  using (true);
create policy tache_ajout on public.tache for insert to authenticated
  with check (public.peut_gerer('MOSQUEE'));
create policy tache_modification on public.tache for update to authenticated
  using (public.peut_gerer('MOSQUEE')) with check (public.peut_gerer('MOSQUEE'));
create policy tache_suppression on public.tache for delete to authenticated
  using (public.peut_gerer('MOSQUEE'));

create policy affectation_lecture on public.affectation for select to authenticated
  using (true);
create policy affectation_ajout on public.affectation for insert to authenticated
  with check (public.peut_gerer('MOSQUEE'));
create policy affectation_modification on public.affectation for update to authenticated
  using (public.peut_gerer('MOSQUEE')) with check (public.peut_gerer('MOSQUEE'));
create policy affectation_suppression on public.affectation for delete to authenticated
  using (public.peut_gerer('MOSQUEE'));

-- -----------------------------------------------------------------------------
-- Notifications et paramètres
-- -----------------------------------------------------------------------------
create policy abonnement_lecture on public.abonnement_push for select to authenticated
  using (profil_id = (select auth.uid()));
create policy abonnement_ajout on public.abonnement_push for insert to authenticated
  with check (profil_id = (select auth.uid()));
create policy abonnement_modification on public.abonnement_push for update to authenticated
  using (profil_id = (select auth.uid())) with check (profil_id = (select auth.uid()));
create policy abonnement_suppression on public.abonnement_push for delete to authenticated
  using (profil_id = (select auth.uid()));

create policy parametre_lecture on public.parametre for select to authenticated
  using (true);
-- chaque paramètre est modifié par la commission qui le gère (Finance : cotisation et rappel ;
-- Mosquée : affiche des horaires de prière)
create policy parametre_modification on public.parametre for update to authenticated
  using (public.peut_gerer(gere_par)) with check (public.peut_gerer(gere_par));
create policy parametre_ajout on public.parametre for insert to authenticated
  with check (public.est_admin_global());
create policy parametre_suppression on public.parametre for delete to authenticated
  using (public.est_admin_global());
