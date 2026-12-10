-- =============================================================================
-- CI-EPT — Migration 5/5 : espaces de stockage des fichiers (Supabase Storage)
--
--   * images          : public (photos des produits, photos d'archives, couvertures,
--                       affiche des horaires de prière) ; ajout réservé aux administrateurs
--   * supports-cours  : privé (PDF des cours) ; chemin <cours_id>/<fichier> ;
--                       lecture par les inscrits du cours, gestion par la Formation
-- =============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('images', 'images', true, 10485760, array['image/png', 'image/jpeg', 'image/webp']),
  ('supports-cours', 'supports-cours', false, 52428800, array['application/pdf'])
on conflict (id) do nothing;

-- images : lecture publique via l'URL ; écriture par les administrateurs
create policy images_ajout on storage.objects for insert to authenticated
  with check (bucket_id = 'images' and public.est_admin());
create policy images_modification on storage.objects for update to authenticated
  using (bucket_id = 'images' and public.est_admin())
  with check (bucket_id = 'images' and public.est_admin());
create policy images_suppression on storage.objects for delete to authenticated
  using (bucket_id = 'images' and public.est_admin());

-- supports-cours : le premier dossier du chemin est l'id du cours
create policy supports_lecture on storage.objects for select to authenticated
  using (
    bucket_id = 'supports-cours'
    and (
      public.peut_gerer('FORMATION')
      or exists (
        select 1 from public.inscription_cours i
        where i.profil_id = (select auth.uid())
          and i.cours_id::text = (storage.foldername(name))[1]
      )
    )
  );
create policy supports_ajout on storage.objects for insert to authenticated
  with check (bucket_id = 'supports-cours' and public.peut_gerer('FORMATION'));
create policy supports_modification on storage.objects for update to authenticated
  using (bucket_id = 'supports-cours' and public.peut_gerer('FORMATION'))
  with check (bucket_id = 'supports-cours' and public.peut_gerer('FORMATION'));
create policy supports_suppression on storage.objects for delete to authenticated
  using (bucket_id = 'supports-cours' and public.peut_gerer('FORMATION'));
