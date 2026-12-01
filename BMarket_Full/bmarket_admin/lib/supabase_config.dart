// Tambahkan inisialisasi Supabase dan autentikasi admin sebelum deployment.
// Admin harus diverifikasi dengan role admin dari database, bukan hanya menyembunyikan menu.
class AdminSupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}
