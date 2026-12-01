import 'package:supabase_flutter/supabase_flutter.dart';

class StoreService {
  final SupabaseClient _db = Supabase.instance.client;

  Future<String> createStore({
    required String storeName,
    String? description,
    String? phone,
    String? address,
  }) async {
    final result = await _db.rpc(
      'bmarket_create_store',
      params: {
        'p_store_name': storeName.trim(),
        'p_description': description?.trim(),
        'p_phone': phone?.trim(),
        'p_address': address?.trim(),
      },
    );

    return result.toString();
  }

  Future<Map<String, dynamic>?> getMyStore() async {
    final user = _db.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    return await _db
        .from('bmarket_stores')
        .select()
        .eq('owner_id', user.id)
        .maybeSingle();
  }
}
