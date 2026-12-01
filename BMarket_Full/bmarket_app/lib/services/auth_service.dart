import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  SupabaseClient? get _db =>
      Supabase.instance.isInitialized ? Supabase.instance.client : null;
  Future<void> signIn(String email, String password) async {
    final db = _db;
    if (db == null) throw Exception('Supabase belum dikonfigurasi.');
    await db.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp(
      String name, String email, String phone, String password) async {
    final db = _db;
    if (db == null) throw Exception('Supabase belum dikonfigurasi.');

    await db.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': name.trim(),
        'phone': phone.trim(),
        'app_source': 'bmarket',
      },
    );
  }

  Future<void> resetPassword(String email) async {
    final db = _db;
    if (db == null) throw Exception('Supabase belum dikonfigurasi.');
    await db.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'bmarket://reset-password',
    );
  }

  Future<void> updatePassword(String password) async {
    final db = _db;
    if (db == null) throw Exception('Supabase belum dikonfigurasi.');
    await db.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signOut() async => _db?.auth.signOut();
}
