class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://kkoykvyhtqxzfsosrzzv.supabase.co',
  );

  // Publishable / anon key aman untuk aplikasi client (RLS aktif di PostgreSQL).
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_Ls8DAJciE0zpls0YK9apYQ_1RBcSxZ4',
  );

  static const String androidRedirectUri = 'io.supabase.jocleancare://login-callback';
}
