-- =============================================================================
-- CI-EPT — Migration 4/4 : données initiales
-- Les 7 commissions et les paramètres de la cotisation.
-- =============================================================================

insert into public.commission (code, nom) values
  ('MOSQUEE',       'Commission Mosquée'),
  ('FORMATION',     'Commission Formation'),
  ('FINANCE',       'Commission Finance'),
  ('SOCIALE',       'Commission Sociale'),
  ('RELATIONS_EXT', 'Commission Relations Extérieures'),
  ('AUDIOVISUEL',   'Commission Audiovisuel'),
  ('FEMININE',      'Commission Féminine')
on conflict (code) do nothing;

insert into public.parametre (cle, valeur) values
  ('MONTANT_COTISATION', '1000.00'),
  ('RAPPEL_JOUR',        '5'),
  ('RAPPEL_MESSAGE',     'Rappel : la cotisation mensuelle de 1 000 FCFA est attendue. Merci pour votre contribution.'),
  ('RAPPEL_ACTIF',       'true')
on conflict (cle) do nothing;
