//Ce fichier sera importé partout dans le code 
//dès qu'on  aura besoin de parler à la base, à l'auth, ou au storage.
// pour l'utiliser: import { supabase } from '../lib/supabase' 

import { createClient } from '@supabase/supabase-js'

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error('Variables Supabase manquantes dans le fichier .env')
}

export const supabase = createClient(supabaseUrl, supabaseAnonKey)