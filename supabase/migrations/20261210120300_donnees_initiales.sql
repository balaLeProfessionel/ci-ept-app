-- =============================================================================
-- CI-EPT — Migration 4/5 : données initiales
-- Les 7 commissions et les paramètres modifiables depuis l'application.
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

-- Chaque paramètre est modifié par le président de la commission indiquée (ou un admin global)
insert into public.parametre (cle, valeur, gere_par) values
  ('MONTANT_COTISATION',    '1000.00', 'FINANCE'),
  ('RAPPEL_JOUR',           '5',       'FINANCE'),
  ('RAPPEL_MESSAGE',        'La cotisation mensuelle (facultative) de 1 000 FCFA est ouverte. Merci à tous ceux qui soutiennent le comité.', 'FINANCE'),
  ('RAPPEL_ACTIF',          'true',    'FINANCE'),
  -- lien de l'affiche des horaires de prière (espace de stockage « images ») ; vide = pas d'affiche
  ('HORAIRES_PRIERE_IMAGE', '',        'MOSQUEE')
on conflict (cle) do nothing;
