
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final db = Supabase.instance.client;
  List<Map<String, dynamic>> addresses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadAddresses();
  }

  Future<void> loadAddresses() async {
    try {
      final user = db.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => loading = false);
        return;
      }

      final result = await db
          .from('bmarket_addresses')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        addresses = List<Map<String, dynamic>>.from(result);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat alamat: $e')),
      );
    }
  }

  Future<void> openAddressForm({Map<String, dynamic>? address}) async {
    final recipient = TextEditingController(
      text: address?['recipient_name']?.toString() ?? '',
    );
    final phone = TextEditingController(
      text: address?['phone']?.toString() ?? '',
    );
    final fullAddress = TextEditingController(
      text: address?['full_address']?.toString() ?? '',
    );
    final city = TextEditingController(
      text: address?['city']?.toString() ?? '',
    );
    final province = TextEditingController(
      text: address?['province']?.toString() ?? '',
    );
    final postalCode = TextEditingController(
      text: address?['postal_code']?.toString() ?? '',
    );

    bool isDefault = address?['is_default'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(address == null ? 'Tambah Alamat' : 'Edit Alamat'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: recipient,
                  decoration: const InputDecoration(labelText: 'Nama penerima'),
                ),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor telepon'),
                ),
                TextField(
                  controller: fullAddress,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Alamat lengkap'),
                ),
                TextField(
                  controller: city,
                  decoration: const InputDecoration(labelText: 'Kota/Kabupaten'),
                ),
                TextField(
                  controller: province,
                  decoration: const InputDecoration(labelText: 'Provinsi'),
                ),
                TextField(
                  controller: postalCode,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Kode pos'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Jadikan alamat utama'),
                  value: isDefault,
                  onChanged: (value) {
                    setDialogState(() => isDefault = value ?? false);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (recipient.text.trim().isEmpty ||
                    phone.text.trim().isEmpty ||
                    fullAddress.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nama, telepon, dan alamat wajib diisi.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      try {
        final user = db.auth.currentUser;
        if (user == null) return;

        final data = {
          'recipient_name': recipient.text.trim(),
          'phone': phone.text.trim(),
          'full_address': fullAddress.text.trim(),
          'city': city.text.trim(),
          'province': province.text.trim(),
          'postal_code': postalCode.text.trim(),
          'is_default': isDefault,
        };

        if (isDefault) {
          await db.from('bmarket_addresses')
              .update({'is_default': false})
              .eq('user_id', user.id);
        }

        if (address == null) {
          await db.from('bmarket_addresses').insert({
            ...data,
            'user_id': user.id,
          });
        } else {
          await db.from('bmarket_addresses')
              .update(data)
              .eq('id', address['id'])
              .eq('user_id', user.id);
        }

        await loadAddresses();

        if (mounted) {
          ScaffoldMessenger.of(this.context).showSnackBar(
            const SnackBar(content: Text('Alamat berhasil disimpan.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(this.context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan alamat: $e')),
          );
        }
      }
    }

    recipient.dispose();
    phone.dispose();
    fullAddress.dispose();
    city.dispose();
    province.dispose();
    postalCode.dispose();
  }

  Future<void> deleteAddress(Map<String, dynamic> address) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content: const Text('Alamat ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final user = db.auth.currentUser;
      if (user == null) return;

      await db.from('bmarket_addresses')
          .delete()
          .eq('id', address['id'])
          .eq('user_id', user.id);

      await loadAddresses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus alamat: $e')),
        );
      }
    }
  }

  Future<void> makeDefault(Map<String, dynamic> address) async {
    final user = db.auth.currentUser;
    if (user == null) return;

    try {
      await db.from('bmarket_addresses')
          .update({'is_default': false})
          .eq('user_id', user.id);

      await db.from('bmarket_addresses')
          .update({'is_default': true})
          .eq('id', address['id'])
          .eq('user_id', user.id);

      await loadAddresses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengatur alamat utama: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alamat Saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openAddressForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Alamat'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : addresses.isEmpty
              ? const Center(child: Text('Belum ada alamat tersimpan.'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: addresses.length,
                  itemBuilder: (context, index) {
                    final item = addresses[index];
                    final isDefault = item['is_default'] == true;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['recipient_name'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                if (isDefault)
                                  const Chip(label: Text('Alamat Utama')),
                              ],
                            ),
                            Text(item['phone'] ?? ''),
                            const SizedBox(height: 6),
                            Text(item['full_address'] ?? ''),
                            Text([
                              item['city'],
                              item['province'],
                              item['postal_code'],
                            ].where((e) => e != null && e.toString().isNotEmpty)
                                .join(', ')),
                            const Divider(),
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton.icon(
                                  onPressed: () => openAddressForm(address: item),
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Edit'),
                                ),
                                TextButton.icon(
                                  onPressed: () => deleteAddress(item),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Hapus'),
                                ),
                                if (!isDefault)
                                  TextButton(
                                    onPressed: () => makeDefault(item),
                                    child: const Text('Jadikan Utama'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
