// Client Supabase unique, partagé par toute l'application (base, authentification, stockage).
// Utilisation : import { supabase } from '@/shared/lib/supabase'
// Les appels à la base se font depuis les fichiers api.ts de chaque module (src/features/<module>/).

import { createClient } from '@supabase/supabase-js'
import { config } from '@/config/env'

export const supabase = createClient(config.supabaseUrl, config.supabaseAnonKey)
