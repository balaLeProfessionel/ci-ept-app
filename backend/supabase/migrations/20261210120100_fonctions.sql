-- =============================================================================
-- CI-EPT — Migration 2/5 : fonctions, triggers et vues
-- Référence : docs/modele-relationnel.md (§6 et §7)
--
-- Toutes les fonctions SECURITY DEFINER fixent search_path = '' et qualifient
-- chaque objet par son schéma, pour éviter tout détournement.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Fonctions d'aide aux règles d'accès
-- -----------------------------------------------------------------------------

-- Amir ou Secrétaire général
create function public.est_admin_global()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profil
    where id = auth.uid() and role in ('AMIR', 'SECRETAIRE_GENERAL')
  );
$$;

-- Président de la commission identifiée par son code
create function public.est_president(p_code public.code_commission)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.commission
    where code = p_code and president_id = auth.uid()
  );
$$;

-- Président de la commission identifiée par son id
create function public.est_president_de(p_commission_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.commission
    where id = p_commission_id and president_id = auth.uid()
  );
$$;

-- Administrateur : admin global ou président d'au moins une commission
create function public.est_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select public.est_admin_global()
      or exists (select 1 from public.commission where president_id = auth.uid());
$$;

-- Peut gérer la section d'une commission : son président ou un admin global
create function public.peut_gerer(p_code public.code_commission)
returns boolean language sql stable security definer set search_path = '' as $$
  select public.est_admin_global() or public.est_president(p_code);
$$;

-- Inscrit au cours
create function public.est_inscrit(p_cours_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.inscription_cours
    where cours_id = p_cours_id and profil_id = auth.uid()
  );
$$;

-- Inscrit au cours auquel appartient la séance
create function public.est_inscrit_seance(p_seance_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.seance s
    join public.inscription_cours i on i.cours_id = s.cours_id
    where s.id = p_seance_id and i.profil_id = auth.uid()
  );
$$;

-- Organisateur d'un événement : président de la commission organisatrice ou admin global
create function public.est_organisateur(p_evenement_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select public.est_admin_global() or exists (
    select 1 from public.evenement e
    join public.commission c on c.id = e.commission_id
    where e.id = p_evenement_id and c.president_id = auth.uid()
  );
$$;

-- Genre de l'utilisateur connecté
create function public.genre_courant()
returns public.genre language sql stable security definer set search_path = '' as $$
  select genre from public.profil where id = auth.uid();
$$;

-- Nombre d'exemplaires disponibles d'un livre (compte tous les emprunts, quelle que soit la personne)
create function public.livre_nb_disponibles(p_livre_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select l.stock_total - (
    select count(*)::integer from public.emprunt e
    where e.livre_id = l.id and e.statut = 'EN_COURS'
  )
  from public.livre l where l.id = p_livre_id;
$$;

-- -----------------------------------------------------------------------------
-- 2. Triggers
-- -----------------------------------------------------------------------------

-- 2.1 Création du profil à l'inscription (Supabase Auth)
-- Le formulaire d'inscription doit envoyer prenom, nom, genre (et telephone) dans les métadonnées.
create function public.creer_profil()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- messages clairs plutôt qu'une erreur de contrainte (l'inscription est refusée dans les deux cas)
  if coalesce(trim(new.raw_user_meta_data ->> 'prenom'), '') = ''
     or coalesce(trim(new.raw_user_meta_data ->> 'nom'), '') = '' then
    raise exception 'Le prénom et le nom sont obligatoires.';
  end if;
  if coalesce(new.raw_user_meta_data ->> 'genre', '') not in ('HOMME', 'FEMME') then
    raise exception 'Le genre est obligatoire (HOMME ou FEMME).';
  end if;

  insert into public.profil (id, email, prenom, nom, telephone, genre, classe)
  values (
    new.id,
    new.email,
    new.raw_user_meta_data ->> 'prenom',
    new.raw_user_meta_data ->> 'nom',
    new.raw_user_meta_data ->> 'telephone',
    (new.raw_user_meta_data ->> 'genre')::public.genre,
    nullif(trim(new.raw_user_meta_data ->> 'classe'), '')
  );
  return new;
end;
$$;

create trigger creer_profil_apres_inscription
  after insert on auth.users
  for each row execute function public.creer_profil();

-- 2.2 Protection du profil : seul un admin global change le rôle ; l'email suit Supabase Auth
create function public.proteger_profil()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- auth.uid() est vide pour les opérations faites depuis le serveur ou Supabase Studio
  if auth.uid() is not null and not public.est_admin_global() then
    if new.role is distinct from old.role then
      raise exception 'Seul l''Amir ou le Secrétaire général peut modifier un rôle.';
    end if;
    if new.email is distinct from old.email then
      raise exception 'L''email se modifie depuis les paramètres du compte.';
    end if;
  end if;
  new.id := old.id;
  return new;
end;
$$;

create trigger proteger_profil_avant_maj
  before update on public.profil
  for each row execute function public.proteger_profil();

-- 2.3 Inscription à un cours réservé à un genre
create function public.verifier_inscription_cours()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_reserve public.genre;
  v_genre   public.genre;
begin
  select reserve_a into v_reserve from public.cours where id = new.cours_id;
  select genre into v_genre from public.profil where id = new.profil_id;
  if v_reserve is not null and v_reserve <> v_genre then
    raise exception 'Ce cours est réservé aux % uniquement.',
      case v_reserve when 'HOMME' then 'hommes' else 'femmes' end;
  end if;
  return new;
end;
$$;

create trigger verifier_inscription_cours_avant_insert
  before insert on public.inscription_cours
  for each row execute function public.verifier_inscription_cours();

-- 2.4 Prix copié dans la ligne de commande (l'historique ne change pas si le prix change)
create function public.copier_prix_ligne()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_prix  numeric(12, 2);
  v_actif boolean;
begin
  select prix, actif into v_prix, v_actif from public.produit where id = new.produit_id;
  if v_prix is null then
    raise exception 'Produit introuvable.';
  end if;
  if not v_actif then
    raise exception 'Ce produit n''est plus disponible dans la boutique.';
  end if;
  new.prix_unitaire := v_prix;
  return new;
end;
$$;

create trigger copier_prix_ligne_avant_insert
  before insert on public.ligne_commande
  for each row execute function public.copier_prix_ligne();

-- 2.5 Contrôle d'un paiement déclaré
create function public.verifier_paiement()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  v_montant_cotisation numeric(12, 2);
  v_commande           record;
  v_total              numeric(12, 2);
begin
  -- un paiement déclaré par un membre démarre toujours en attente
  if auth.uid() is not null then
    new.statut := 'EN_ATTENTE';
    new.valide_par := null;
  end if;

  if new.type = 'COTISATION' then
    select valeur::numeric(12, 2) into v_montant_cotisation
    from public.parametre where cle = 'MONTANT_COTISATION';
    if v_montant_cotisation is null then
      raise exception 'Paramètre MONTANT_COTISATION manquant.';
    end if;
    if new.montant is distinct from v_montant_cotisation then
      raise exception 'Le montant de la cotisation doit être de % FCFA.', v_montant_cotisation;
    end if;

  elsif new.type = 'COMMANDE' then
    select * into v_commande from public.commande where id = new.commande_id;
    if not found then
      raise exception 'Commande introuvable.';
    end if;
    if v_commande.profil_id is distinct from new.profil_id then
      raise exception 'Cette commande appartient à un autre membre.';
    end if;
    if v_commande.statut is distinct from 'EN_ATTENTE' then
      raise exception 'Cette commande n''est plus en attente de paiement.';
    end if;
    select coalesce(sum(quantite * prix_unitaire), 0) into v_total
    from public.ligne_commande where commande_id = new.commande_id;
    if new.montant is distinct from v_total then
      raise exception 'Le montant doit être égal au total de la commande (% FCFA).', v_total;
    end if;
  end if;

  return new;
end;
$$;

create trigger verifier_paiement_avant_insert
  before insert on public.paiement
  for each row execute function public.verifier_paiement();

-- -----------------------------------------------------------------------------
-- 3. Fonctions métier appelées par l'application (RPC)
-- Chacune vérifie les droits et s'exécute en « tout ou rien ».
--
-- Règles à respecter pour toute nouvelle fonction de cette section :
--   * SECURITY DEFINER contourne la RLS : la fonction doit commencer par son propre
--     contrôle d'autorisation (public.peut_gerer(...)) ou filtrer sur auth.uid() ;
--   * verrous toujours dans le même ordre : paiement → commande → produits,
--     et les produits triés par id (order by), pour éviter les interblocages.
-- -----------------------------------------------------------------------------

-- 3.1 Passer une commande à partir du panier
-- p_lignes : [{"produit_id": "...", "quantite": 2}, ...]
create function public.passer_commande(p_lignes jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_commande_id uuid;
  v_ligne       jsonb;
begin
  if auth.uid() is null then
    raise exception 'Vous devez être connecté.';
  end if;
  if p_lignes is null or jsonb_typeof(p_lignes) <> 'array' or jsonb_array_length(p_lignes) = 0 then
    raise exception 'Le panier est vide.';
  end if;

  insert into public.commande (profil_id) values (auth.uid()) returning id into v_commande_id;

  for v_ligne in select * from jsonb_array_elements(p_lignes) loop
    insert into public.ligne_commande (commande_id, produit_id, quantite, prix_unitaire)
    values (v_commande_id, (v_ligne ->> 'produit_id')::uuid, (v_ligne ->> 'quantite')::integer, 0);
    -- prix_unitaire est remplacé par le prix du produit (trigger copier_prix_ligne)
  end loop;

  return v_commande_id;
end;
$$;

-- 3.2 Confirmer un paiement (président Finance) ; valide la commande associée et décrémente le stock
create function public.confirmer_paiement(p_paiement_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_paiement public.paiement;
  v_ligne    record;
begin
  if not public.peut_gerer('FINANCE') then
    raise exception 'Action réservée au président de la commission Finance.';
  end if;

  select * into v_paiement from public.paiement where id = p_paiement_id for update;
  if not found then
    raise exception 'Paiement introuvable.';
  end if;
  if v_paiement.statut <> 'EN_ATTENTE' then
    raise exception 'Ce paiement a déjà été traité.';
  end if;

  if v_paiement.type = 'COMMANDE' then
    perform 1 from public.commande where id = v_paiement.commande_id and statut = 'EN_ATTENTE' for update;
    if not found then
      raise exception 'La commande associée n''est plus en attente.';
    end if;
    for v_ligne in
      select lc.produit_id, lc.quantite, p.nom, p.stock
      from public.ligne_commande lc
      join public.produit p on p.id = lc.produit_id
      where lc.commande_id = v_paiement.commande_id
      order by lc.produit_id
      for update of p
    loop
      if v_ligne.stock < v_ligne.quantite then
        raise exception 'Stock insuffisant pour « % » (% en stock, % demandé(s)).',
          v_ligne.nom, v_ligne.stock, v_ligne.quantite;
      end if;
      update public.produit set stock = stock - v_ligne.quantite where id = v_ligne.produit_id;
    end loop;
    update public.commande set statut = 'VALIDEE' where id = v_paiement.commande_id;
  end if;

  begin
    update public.paiement
    set statut = 'CONFIRME', valide_par = auth.uid()
    where id = p_paiement_id;
  exception when unique_violation then
    raise exception 'Une cotisation est déjà confirmée pour ce membre et ce mois.';
  end;
end;
$$;

-- 3.3 Rejeter un paiement (président Finance)
create function public.rejeter_paiement(p_paiement_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('FINANCE') then
    raise exception 'Action réservée au président de la commission Finance.';
  end if;
  update public.paiement
  set statut = 'REJETE', valide_par = auth.uid()
  where id = p_paiement_id and statut = 'EN_ATTENTE';
  if not found then
    raise exception 'Paiement introuvable ou déjà traité.';
  end if;
end;
$$;

-- 3.4 Annuler une commande en attente (président Finance)
create function public.annuler_commande(p_commande_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('FINANCE') then
    raise exception 'Action réservée au président de la commission Finance.';
  end if;
  update public.commande set statut = 'ANNULEE'
  where id = p_commande_id and statut = 'EN_ATTENTE';
  if not found then
    raise exception 'Commande introuvable ou déjà traitée.';
  end if;
  -- un paiement encore en attente pour cette commande est rejeté
  update public.paiement set statut = 'REJETE', valide_par = auth.uid()
  where commande_id = p_commande_id and statut = 'EN_ATTENTE';
end;
$$;

-- 3.4 bis Suivi du retrait au local (président Finance) : VALIDEE → PRETE → RETIREE
create function public.marquer_commande_prete(p_commande_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('FINANCE') then
    raise exception 'Action réservée au président de la commission Finance.';
  end if;
  update public.commande set statut = 'PRETE'
  where id = p_commande_id and statut = 'VALIDEE';
  if not found then
    raise exception 'Seule une commande payée (validée) peut être marquée prête.';
  end if;
end;
$$;

create function public.marquer_commande_retiree(p_commande_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('FINANCE') then
    raise exception 'Action réservée au président de la commission Finance.';
  end if;
  update public.commande set statut = 'RETIREE'
  where id = p_commande_id and statut = 'PRETE';
  if not found then
    raise exception 'Seule une commande prête peut être marquée retirée.';
  end if;
end;
$$;

-- 3.5 Valider un emprunt (président Mosquée) : durée d'un mois
create function public.valider_emprunt(p_emprunt_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_emprunt public.emprunt;
begin
  if not public.peut_gerer('MOSQUEE') then
    raise exception 'Action réservée au gérant de la bibliothèque.';
  end if;

  select * into v_emprunt from public.emprunt where id = p_emprunt_id for update;
  if not found or v_emprunt.statut <> 'DEMANDE' then
    raise exception 'Demande d''emprunt introuvable ou déjà traitée.';
  end if;

  -- verrouille le livre pour éviter deux validations simultanées du dernier exemplaire
  perform 1 from public.livre where id = v_emprunt.livre_id for update;
  if public.livre_nb_disponibles(v_emprunt.livre_id) <= 0 then
    raise exception 'Aucun exemplaire de ce livre n''est disponible.';
  end if;

  update public.emprunt
  set statut = 'EN_COURS',
      date_emprunt = current_date,
      date_retour_prevue = (current_date + interval '1 month')::date,
      valide_par = auth.uid()
  where id = p_emprunt_id;
end;
$$;

-- 3.6 Refuser une demande d'emprunt (président Mosquée)
create function public.refuser_emprunt(p_emprunt_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('MOSQUEE') then
    raise exception 'Action réservée au gérant de la bibliothèque.';
  end if;
  update public.emprunt set statut = 'REFUSE', valide_par = auth.uid()
  where id = p_emprunt_id and statut = 'DEMANDE';
  if not found then
    raise exception 'Demande d''emprunt introuvable ou déjà traitée.';
  end if;
end;
$$;

-- 3.7 Renouveler un emprunt (le membre emprunteur) : +1 mois
create function public.renouveler_emprunt(p_emprunt_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.emprunt
  set date_retour_prevue = (date_retour_prevue + interval '1 month')::date
  where id = p_emprunt_id and statut = 'EN_COURS' and profil_id = auth.uid();
  if not found then
    raise exception 'Emprunt introuvable ou non renouvelable.';
  end if;
end;
$$;

-- 3.8 Enregistrer le retour d'un livre (président Mosquée)
create function public.enregistrer_retour(p_emprunt_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.peut_gerer('MOSQUEE') then
    raise exception 'Action réservée au gérant de la bibliothèque.';
  end if;
  update public.emprunt set statut = 'RENDU', date_retour_effective = current_date
  where id = p_emprunt_id and statut = 'EN_COURS';
  if not found then
    raise exception 'Emprunt introuvable ou déjà rendu.';
  end if;
end;
$$;

-- -----------------------------------------------------------------------------
-- 4. Vues (attributs dérivés et profil public)
-- -----------------------------------------------------------------------------

-- Livres avec le nombre d'exemplaires disponibles
create view public.v_livre_disponibilite with (security_invoker = true) as
select l.*, public.livre_nb_disponibles(l.id) as nb_disponibles
from public.livre l;

-- Commandes avec leur total
create view public.v_commande_total with (security_invoker = true) as
select c.*, coalesce(sum(lc.quantite * lc.prix_unitaire), 0)::numeric(12, 2) as total
from public.commande c
left join public.ligne_commande lc on lc.commande_id = c.id
group by c.id;

-- Progression du membre connecté dans chaque cours (séances visibles = cours où il est inscrit)
create view public.v_progression_cours with (security_invoker = true) as
select
  s.cours_id,
  count(*)::integer                                    as nb_seances,
  count(ss.ecoutee_le)::integer                        as nb_ecoutees,
  count(s.quiz_url)::integer                           as nb_quiz,
  count(*) filter (where ss.quiz_reussi)::integer      as nb_quiz_reussis
from public.seance s
left join public.suivi_seance ss on ss.seance_id = s.id and ss.profil_id = auth.uid()
group by s.cours_id;

-- Profil public : seulement le prénom et le nom (planning, auteurs, responsables…).
-- L'email et le téléphone restent visibles uniquement par le membre lui-même et les administrateurs.
-- La fonction lit tous les profils (SECURITY DEFINER) mais ne renvoie que ces trois colonnes ;
-- la vue reste en security_invoker.
create function public.profils_publics()
returns table (id uuid, prenom text, nom text)
language sql stable security definer set search_path = '' as $$
  select p.id, p.prenom, p.nom from public.profil p;
$$;

create view public.v_profil_public with (security_invoker = true) as
select id, prenom, nom from public.profils_publics();

-- -----------------------------------------------------------------------------
-- 5. Droits d'exécution : réservés aux utilisateurs connectés
-- -----------------------------------------------------------------------------
revoke execute on all functions in schema public from public, anon;

grant execute on function
  public.est_admin_global(),
  public.est_president(public.code_commission),
  public.est_president_de(uuid),
  public.est_admin(),
  public.peut_gerer(public.code_commission),
  public.est_inscrit(uuid),
  public.est_inscrit_seance(uuid),
  public.est_organisateur(uuid),
  public.genre_courant(),
  public.livre_nb_disponibles(uuid),
  public.profils_publics(),
  public.passer_commande(jsonb),
  public.confirmer_paiement(uuid),
  public.rejeter_paiement(uuid),
  public.annuler_commande(uuid),
  public.marquer_commande_prete(uuid),
  public.marquer_commande_retiree(uuid),
  public.valider_emprunt(uuid),
  public.refuser_emprunt(uuid),
  public.renouveler_emprunt(uuid),
  public.enregistrer_retour(uuid)
to authenticated;

revoke all on public.v_profil_public from anon;
grant select on public.v_profil_public to authenticated;
