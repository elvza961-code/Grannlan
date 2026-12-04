/**
 * Public runtime config. Only EXPO_PUBLIC_* variables are inlined into the app bundle,
 * so never put secrets here. Copy apps/mobile/.env.example to apps/mobile/.env.
 */
export const env = {
  supabaseUrl: process.env.EXPO_PUBLIC_SUPABASE_URL ?? '',
  supabaseAnonKey: process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY ?? '',
};

export const isSupabaseConfigured = Boolean(env.supabaseUrl && env.supabaseAnonKey);
