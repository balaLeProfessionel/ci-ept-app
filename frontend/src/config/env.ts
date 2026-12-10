// Configuration de l'application, lue depuis les variables d'environnement.
// Seules les variables préfixées VITE_ sont visibles dans le navigateur :
// n'y mettre que des valeurs publiques (jamais la clé service_role).
// Chaque environnement (local, test, production) a ses propres valeurs : voir .env.example.

function requise(nom: string, valeur: string | undefined): string {
  if (!valeur) {
    throw new Error(`Variable d'environnement manquante : ${nom} (voir .env.example)`)
  }
  return valeur
}

export const config = {
  supabaseUrl: requise('VITE_SUPABASE_URL', import.meta.env.VITE_SUPABASE_URL),
  supabaseAnonKey: requise('VITE_SUPABASE_ANON_KEY', import.meta.env.VITE_SUPABASE_ANON_KEY),
} as const
