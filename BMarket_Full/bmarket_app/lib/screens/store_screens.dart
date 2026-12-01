import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_theme.dart';
import '../services/store_service.dart';
import '../services/product_service.dart';
import 'profile_edit_screen.dart';
import 'address_screen.dart';
import 'payment_methods_screen.dart';
import 'seller_orders_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onOpenAuth, onSeller;

  const ProfileScreen({
    super.key,
    required this.onOpenAuth,
    required this.onSeller,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>?> profileFuture;

  @override
  void initState() {
    super.initState();
    profileFuture = loadProfile();
  }

  Future<Map<String, dynamic>?> loadProfile() async {
    final db = Supabase.instance.client;
    final user = db.auth.currentUser;

    if (user == null) return null;

    return await db
        .from('bmarket_profiles')
        .select('full_name, phone, photo_url')
        .eq('id', user.id)
        .maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: ListView(
        children: [
          const SizedBox(height: 20),
          FutureBuilder<Map<String, dynamic>?>(
            future: profileFuture,
            builder: (context, snapshot) {
              final photoUrl = snapshot.data?['photo_url']?.toString();
              if (photoUrl != null && photoUrl.trim().isNotEmpty) {
                return CircleAvatar(
                  radius: 42,
                  backgroundImage: NetworkImage(photoUrl),
                );
              }
              return const CircleAvatar(
                radius: 42,
                child: Icon(Icons.person, size: 48),
              );
            },
          ),
          const SizedBox(height: 12),
          if (user == null)
            const Center(
              child: Text(
                'Pengguna BMarket',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>?>(
              future: profileFuture,
              builder: (context, snapshot) {
                final name = snapshot.data?['full_name'] as String?;
                return Column(
                  children: [
                    Text(
                      name?.isNotEmpty == true ? name! : 'Pengguna BMarket',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(user.email ?? ''),
                    if (snapshot.hasError)
                      const Text(
                        'Profil belum dapat dimuat',
                        style: TextStyle(color: Colors.red),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 20),
          if (user == null)
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Login / Daftar'),
              onTap: widget.onOpenAuth,
            ),
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('Mulai Berjualan / Dashboard Penjual'),
            onTap: widget.onSeller,
          ),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Profil'),
              onTap: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileEditScreen(),
                  ),
                );

                if (changed == true && mounted) {
                  setState(() {
                    profileFuture = loadProfile();
                  });
                }
              },
            ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Alamat Saya'),
            onTap: () {
              if (user == null) {
                widget.onOpenAuth();
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddressScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.payment),
            title: const Text('Metode Pembayaran'),
            onTap: () {
              if (user == null) {
                widget.onOpenAuth();
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PaymentMethodsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Pengaturan'),
            onTap: () {
              if (user == null) {
                widget.onOpenAuth();
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    onLogout: () async {
                      await Supabase.instance.client.auth.signOut();
                      if (mounted) {
                        setState(() {
                          profileFuture = loadProfile();
                        });
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  final Future<void> Function() onLogout;

  const SettingsScreen({super.key, required this.onLogout});

  Future<void> confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun BMarket?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await onLogout();
      if (context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal keluar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Keluar',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('Keluar dari akun BMarket'),
            onTap: () => confirmLogout(context),
          ),
        ],
      ),
    );
  }
}

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  late Future<Map<String, dynamic>?> storeFuture;
  bool saving = false;

  String? errorMessage;
  String? statsStoreId;
  Future<Map<String, int>>? statsFuture;

  Future<Map<String, int>> loadDashboardStats(String storeId) async {
    final results = await Future.wait([
      Supabase.instance.client
          .from('bmarket_products')
          .select('id')
          .eq('store_id', storeId)
          .eq('status', 'active'),
      Supabase.instance.client.rpc('bmarket_seller_get_orders'),
    ]);

    final products = results[0] as List<dynamic>;
    final orderRows = results[1] as List<dynamic>;

    final orders =
        orderRows.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    return {
      'products': products.length,
      'newOrders': orders.where((o) => o['status'] == 'paid').length,
      'shipping': orders.where((o) => o['status'] == 'processing').length,
    };
  }

  @override
  void initState() {
    super.initState();
    storeFuture = StoreService().getMyStore();
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  Future<void> createStore() async {
    if (nameController.text.trim().isEmpty) {
      setState(() => errorMessage = 'Nama toko wajib diisi.');
      return;
    }

    setState(() {
      saving = true;
      errorMessage = null;
    });

    try {
      await StoreService().createStore(
        storeName: nameController.text,
        description: descriptionController.text,
        phone: phoneController.text,
        address: addressController.text,
      );

      if (!mounted) return;

      setState(() {
        storeFuture = StoreService().getMyStore();
        saving = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: storeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Seller Center')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Seller Center')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat data toko.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      setState(() {
                        storeFuture = StoreService().getMyStore();
                      });
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final store = snapshot.data;

        if (store != null) {
          final id = store['id'].toString();
          if (statsStoreId != id) {
            statsStoreId = id;
            statsFuture = loadDashboardStats(id);
          }
        }

        if (store == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Buka Toko')),
            body: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Icon(
                  Icons.storefront,
                  size: 65,
                  color: AppTheme.darkGreen,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Mulai Berjualan di BMarket',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama toko *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi toko',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon toko',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Alamat toko',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: saving ? null : createStore,
                  child: saving
                      ? const CircularProgressIndicator()
                      : const Text('Buat Toko'),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Seller Center')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.green,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Toko Saya',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      store['store_name']?.toString() ?? 'Toko BMarket',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Penjualan hari ini',
                      style: TextStyle(color: Colors.white),
                    ),
                    const Text(
                      'Rp 0',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FutureBuilder<Map<String, int>>(
                future: statsFuture,
                builder: (context, statsSnapshot) {
                  final stats = statsSnapshot.data;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _Metric(
                        'Pesanan Baru',
                        stats == null ? '...' : stats['newOrders'].toString(),
                      ),
                      _Metric(
                        'Produk Aktif',
                        stats == null ? '...' : stats['products'].toString(),
                      ),
                      _Metric(
                        'Perlu Dikirim',
                        stats == null ? '...' : stats['shipping'].toString(),
                      ),
                      const _Metric('Saldo Tersedia', 'Rp 0'),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.add_box_outlined),
                title: const Text('Tambah Produk'),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddProductScreen(),
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    statsFuture = loadDashboardStats(store['id'].toString());
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text('Daftar Produk'),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SellerProductsScreen(),
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    statsFuture = loadDashboardStats(store['id'].toString());
                  });
                },
              ),
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Kelola Pesanan'),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SellerOrdersScreen(),
                    ),
                  );
                  if (!mounted) return;
                  setState(() {
                    statsFuture = loadDashboardStats(store['id'].toString());
                  });
                },
              ),
              const ListTile(
                leading: Icon(Icons.account_balance_wallet_outlined),
                title: Text('Saldo dan Pencairan'),
              ),
              const ListTile(
                leading: Icon(Icons.store_outlined),
                title: Text('Pengaturan Toko'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  final String title, value;
  const _Metric(this.title, this.value);
  @override
  Widget build(BuildContext c) => Container(
      width: MediaQuery.sizeOf(c).width / 2 - 27,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.black54)),
        Text(value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkGreen))
      ]));
}

class _VariantAttributeDraft {
  final TextEditingController nameController = TextEditingController();
  final List<TextEditingController> valueControllers = [
    TextEditingController(),
  ];

  void dispose() {
    nameController.dispose();
    for (final controller in valueControllers) {
      controller.dispose();
    }
  }
}

class _VariantCombinationDraft {
  final Map<String, String> values;
  final TextEditingController skuController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();

  _VariantCombinationDraft(this.values);

  String get combinationKey =>
      values.entries.map((e) => '${e.key}=${e.value}').join('|');

  void dispose() {
    skuController.dispose();
    priceController.dispose();
    stockController.dispose();
  }
}

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final lengthController = TextEditingController();
  final widthController = TextEditingController();
  final heightController = TextEditingController();
  final weightController = TextEditingController();

  final productService = ProductService();
  final picker = ImagePicker();

  List<Map<String, dynamic>> categories = [];
  String? categoryId;
  String? storeId;
  XFile? selectedImage;
  Uint8List? selectedImageBytes;
  final List<XFile> selectedAdditionalImages = [];
  final List<Uint8List> selectedAdditionalImageBytes = [];
  bool loading = true;
  bool saving = false;
  bool hasVariants = false;
  final List<_VariantAttributeDraft> variantAttributes = [];

  final List<_VariantCombinationDraft> variantCombinations = [];

  void generateVariantCombinations() {
    if (variantAttributes.isEmpty) {
      setState(() => errorMessage = 'Tambahkan minimal satu atribut.');
      return;
    }

    final attributes = <MapEntry<String, List<String>>>[];
    final usedNames = <String>{};

    for (final attribute in variantAttributes) {
      final name = attribute.nameController.text.trim();

      if (name.isEmpty || !usedNames.add(name.toLowerCase())) {
        setState(() =>
            errorMessage = 'Nama atribut wajib diisi dan tidak boleh sama.');
        return;
      }

      final values = attribute.valueControllers
          .map((controller) => controller.text.trim())
          .toList();

      if (values.any((value) => value.isEmpty) ||
          values.map((value) => value.toLowerCase()).toSet().length !=
              values.length) {
        setState(() => errorMessage =
            'Nilai atribut wajib diisi dan tidak boleh duplikat.');
        return;
      }

      attributes.add(MapEntry(name, values));
    }

    final combinations = <Map<String, String>>[];

    void build(int index, Map<String, String> current) {
      if (combinations.length > 100) return;

      if (index == attributes.length) {
        combinations.add(Map<String, String>.from(current));
        return;
      }

      final attribute = attributes[index];

      for (final value in attribute.value) {
        current[attribute.key] = value;
        build(index + 1, current);
        if (combinations.length > 100) return;
      }

      current.remove(attribute.key);
    }

    build(0, {});

    if (combinations.isEmpty || combinations.length > 100) {
      setState(() => errorMessage =
          'Kombinasi varian maksimal 100. Kurangi jumlah nilai atribut.');
      return;
    }

    final oldDrafts = {
      for (final draft in variantCombinations) draft.combinationKey: draft,
    };

    final newDrafts = <_VariantCombinationDraft>[];

    for (final values in combinations) {
      final key = values.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('|');

      final existing = oldDrafts.remove(key);
      newDrafts.add(existing ?? _VariantCombinationDraft(values));
    }

    for (final draft in oldDrafts.values) {
      draft.dispose();
    }

    setState(() {
      variantCombinations
        ..clear()
        ..addAll(newDrafts);
      errorMessage = null;
    });
  }

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final store = await StoreService().getMyStore();

      if (store == null) {
        throw Exception('Toko belum tersedia. Silakan buat toko dahulu.');
      }

      final loadedCategories = await productService.getCategories();

      if (!mounted) return;

      setState(() {
        storeId = store['id'].toString();
        categories = loadedCategories;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        loading = false;
      });
    }
  }

  Future<void> chooseImage() async {
    try {
      final images = await picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (images.isEmpty || !mounted) return;

      if (images.length > 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maksimal 10 foto produk.')),
        );
        return;
      }

      final bytes = await Future.wait(
        images.map((image) => image.readAsBytes()),
      );

      if (!mounted) return;

      setState(() {
        selectedImage = images.first;
        selectedImageBytes = bytes.first;
        selectedAdditionalImages
          ..clear()
          ..addAll(images.skip(1));
        selectedAdditionalImageBytes
          ..clear()
          ..addAll(bytes.skip(1));
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  void addVariantAttribute() {
    if (variantAttributes.length >= 10) return;
    setState(() => variantAttributes.add(_VariantAttributeDraft()));
  }

  void removeVariantAttribute(int index) {
    setState(() {
      variantAttributes.removeAt(index).dispose();
    });
  }

  void addVariantValue(int attributeIndex) {
    final attribute = variantAttributes[attributeIndex];
    if (attribute.valueControllers.length >= 30) return;

    setState(() {
      attribute.valueControllers.add(TextEditingController());
    });
  }

  void removeVariantValue(int attributeIndex, int valueIndex) {
    final attribute = variantAttributes[attributeIndex];
    if (attribute.valueControllers.length <= 1) return;

    setState(() {
      attribute.valueControllers.removeAt(valueIndex).dispose();
    });
  }

  Future<void> saveProduct() async {
    final name = nameController.text.trim();
    final priceText = priceController.text.trim();
    final stockText = stockController.text.trim();

    if (name.isEmpty || priceText.isEmpty || stockText.isEmpty) {
      setState(() => errorMessage = 'Nama, harga, dan stok wajib diisi.');
      return;
    }

    final price = int.tryParse(priceText);
    final stock = int.tryParse(stockText);

    if (price == null || price <= 0) {
      setState(() => errorMessage = 'Harga harus berupa angka lebih dari 0.');
      return;
    }

    if (stock == null || stock < 0) {
      setState(() => errorMessage = 'Stok harus berupa angka 0 atau lebih.');
      return;
    }

    if (storeId == null) {
      setState(() => errorMessage = 'ID toko tidak ditemukan.');
      return;
    }

    final length = double.tryParse(
      lengthController.text.trim().replaceAll(',', '.'),
    );
    final width = double.tryParse(
      widthController.text.trim().replaceAll(',', '.'),
    );
    final height = double.tryParse(
      heightController.text.trim().replaceAll(',', '.'),
    );
    final weight = int.tryParse(weightController.text.trim());

    if ((lengthController.text.trim().isNotEmpty &&
            (length == null || length <= 0)) ||
        (widthController.text.trim().isNotEmpty &&
            (width == null || width <= 0)) ||
        (heightController.text.trim().isNotEmpty &&
            (height == null || height <= 0)) ||
        (weightController.text.trim().isNotEmpty &&
            (weight == null || weight < 1 || weight > 50000))) {
      setState(() {
        errorMessage =
            'Dimensi harus lebih dari 0 dan berat maksimal 50.000 gram.';
      });
      return;
    }

    setState(() {
      saving = true;
      errorMessage = null;
    });

    try {
      String? imageUrl;

      if (selectedImage != null) {
        imageUrl = await productService.uploadProductImage(
          storeId: storeId!,
          image: selectedImage!,
        );
      }

      final createdProduct = await productService.createSellerProduct(
        storeId: storeId!,
        name: name,
        price: price,
        stock: stock,
        description: descriptionController.text,
        categoryId: categoryId,
        imageUrl: imageUrl,
        lengthCm: length,
        widthCm: width,
        heightCm: height,
        weightGrams: weight,
      );

      if (selectedAdditionalImages.isNotEmpty) {
        await productService.uploadAdditionalProductImages(
          productId: createdProduct['id'].toString(),
          storeId: storeId!,
          images: selectedAdditionalImages,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk berhasil disimpan!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Gagal menyimpan produk: $e';
        saving = false;
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    lengthController.dispose();
    widthController.dispose();
    heightController.dispose();
    weightController.dispose();

    for (final attribute in variantAttributes) {
      attribute.dispose();
    }
    for (final variant in variantCombinations) {
      variant.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tambah Produk')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (errorMessage != null && storeId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tambah Produk')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      loading = true;
                      errorMessage = null;
                    });
                    loadData();
                  },
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Produk')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Nama produk *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi produk',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga (Rupiah) *',
              hintText: 'Contoh: 150000',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: stockController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Stok *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Produk memiliki varian',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('Contoh: warna, ukuran, atau kapasitas'),
            value: hasVariants,
            onChanged: saving
                ? null
                : (value) {
                    setState(() {
                      hasVariants = value;
                      if (value && variantAttributes.isEmpty) {
                        variantAttributes.add(_VariantAttributeDraft());
                      }
                    });
                  },
          ),
          if (hasVariants) ...[
            const SizedBox(height: 8),
            ...List.generate(variantAttributes.length, (attributeIndex) {
              final attribute = variantAttributes[attributeIndex];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Atribut ${attributeIndex + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: saving
                                ? null
                                : () => removeVariantAttribute(attributeIndex),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      TextField(
                        controller: attribute.nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama atribut (contoh: Warna)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(attribute.valueControllers.length,
                          (valueIndex) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller:
                                      attribute.valueControllers[valueIndex],
                                  decoration: InputDecoration(
                                    labelText: 'Nilai ${valueIndex + 1}',
                                    hintText: 'Contoh: Hitam',
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: saving ||
                                        attribute.valueControllers.length <= 1
                                    ? null
                                    : () => removeVariantValue(
                                          attributeIndex,
                                          valueIndex,
                                        ),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                            ],
                          ),
                        );
                      }),
                      TextButton.icon(
                        onPressed: saving
                            ? null
                            : () => addVariantValue(attributeIndex),
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah nilai'),
                      ),
                    ],
                  ),
                ),
              );
            }),
            OutlinedButton.icon(
              onPressed: saving || variantAttributes.length >= 10
                  ? null
                  : addVariantAttribute,
              icon: const Icon(Icons.add),
              label: const Text('Tambah atribut'),
            ),
          ],
          const SizedBox(height: 14),
          if (hasVariants) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: saving ? null : generateVariantCombinations,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Buat kombinasi varian'),
              ),
            ),
            if (variantCombinations.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Daftar Varian (${variantCombinations.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              ...List.generate(variantCombinations.length, (index) {
                final variant = variantCombinations[index];
                final description = variant.values.entries
                    .map((entry) => '${entry.key}: ${entry.value}')
                    .join(' • ');

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          description,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: variant.skuController,
                          decoration: const InputDecoration(
                            labelText: 'SKU (Opsional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: variant.priceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga varian (Rp)',
                            prefixText: 'Rp ',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: variant.stockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stok varian',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
          const SizedBox(height: 14),
          const Text(
            'Informasi Pengiriman (Opsional)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: lengthController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Panjang (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: widthController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Lebar (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: heightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tinggi (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: weightController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Berat (gram, maksimal 50.000)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: categoryId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategori produk',
              border: OutlineInputBorder(),
            ),
            items: categories.map((category) {
              return DropdownMenuItem<String>(
                value: category['id'].toString(),
                child: Text(category['name'].toString()),
              );
            }).toList(),
            onChanged: (value) => setState(() => categoryId = value),
          ),
          const SizedBox(height: 18),
          Text(
            'Foto Produk (${1 + selectedAdditionalImages.length}/10)',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: saving ? null : chooseImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Pilih Foto Produk (Maksimal 10)'),
          ),
          if (selectedImageBytes != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                selectedImageBytes!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Foto utama'),
          ],
          if (selectedAdditionalImageBytes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: selectedAdditionalImageBytes.map((bytes) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    bytes,
                    width: 85,
                    height: 85,
                    fit: BoxFit.cover,
                  ),
                );
              }).toList(),
            ),
            const Text('Foto tambahan'),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: saving ? null : saveProduct,
            child: saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan Produk'),
          ),
        ],
      ),
    );
  }
}

class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  late Future<List<dynamic>> productsFuture;
  String? storeId;

  @override
  void initState() {
    super.initState();
    productsFuture = loadProducts();
  }

  Future<List<dynamic>> loadProducts() async {
    final store = await StoreService().getMyStore();

    if (store == null) {
      throw Exception('Toko belum tersedia.');
    }

    storeId = store['id'].toString();

    return ProductService().getSellerProducts(storeId!);
  }

  String formatPrice(dynamic value) {
    final amount = (value as num?)?.toInt() ?? 0;
    final digits = amount.toString();
    final result = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }
    return 'Rp $result';
  }

  Future<void> refreshProducts() async {
    final future = loadProducts();
    setState(() => productsFuture = future);
    try {
      await future;
    } catch (_) {}
  }

  Future<void> showProductDetail(Map<String, dynamic> product) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerProductDetailScreen(product: product),
      ),
    );
  }

  Future<void> editProduct(Map<String, dynamic> product) async {
    if (storeId == null) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProductScreen(
          product: product,
          storeId: storeId!,
        ),
      ),
    );

    if (result == true && mounted) {
      await refreshProducts();
    }
  }

  Future<void> deleteProduct(Map<String, dynamic> product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text(
          'Apakah Anda yakin ingin menghapus '
          '"${product['name'] ?? 'produk ini'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || storeId == null) return;

    try {
      await ProductService().deleteSellerProduct(
        productId: product['id'].toString(),
        storeId: storeId!,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk berhasil dihapus.')),
      );

      await refreshProducts();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus produk: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Produk'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Gagal memuat produk:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final products = snapshot.data ?? [];

          if (products.isEmpty) {
            return const Center(
              child: Text('Belum ada produk. Silakan tambahkan produk.'),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshProducts,
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.66,
              ),
              itemBuilder: (context, index) {
                final product = Map<String, dynamic>.from(products[index]);

                final imageUrl = product['image_url']?.toString() ?? '';
                final stock = (product['stock'] as num?)?.toInt() ?? 0;
                final status = product['status']?.toString() ?? 'unknown';

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => showProductDetail(product),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              imageUrl.isEmpty
                                  ? Container(
                                      color: Colors.black12,
                                      child: const Icon(
                                        Icons.image_not_supported,
                                        size: 42,
                                      ),
                                    )
                                  : Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                        color: Colors.black12,
                                        child: const Icon(
                                          Icons.broken_image,
                                          size: 42,
                                        ),
                                      ),
                                    ),
                              Positioned(
                                right: 4,
                                top: 4,
                                child: PopupMenuButton<String>(
                                  color: Theme.of(context).colorScheme.surface,
                                  onSelected: (value) {
                                    if (value == 'detail') {
                                      showProductDetail(product);
                                    } else if (value == 'edit') {
                                      editProduct(product);
                                    } else if (value == 'delete') {
                                      deleteProduct(product);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'detail',
                                      child: ListTile(
                                        leading:
                                            Icon(Icons.visibility_outlined),
                                        title: Text('Detail'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: ListTile(
                                        leading: Icon(Icons.edit_outlined),
                                        title: Text('Edit'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: ListTile(
                                        leading: Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                        title: Text('Hapus'),
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(9, 8, 9, 2),
                          child: Text(
                            product['name']?.toString() ?? 'Tanpa nama',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          child: Text(
                            formatPrice(product['price']),
                            style: const TextStyle(
                              color: Colors.deepOrange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(9, 3, 9, 8),
                          child: Text(
                            'Stok: $stock • $status',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// =========================================================================

class SellerProductDetailScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const SellerProductDetailScreen({
    super.key,
    required this.product,
  });

  String formatPrice(dynamic value) {
    final amount = (value as num?)?.toInt() ?? 0;
    final digits = amount.toString();
    final result = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write('.');
      }
      result.write(digits[i]);
    }
    return 'Rp $result';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = product['image_url']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: imageUrl.isEmpty
                ? Container(
                    height: 260,
                    color: Colors.black12,
                    child: const Icon(Icons.image, size: 60),
                  )
                : Image.network(
                    imageUrl,
                    height: 260,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 260,
                      color: Colors.black12,
                      child: const Icon(Icons.broken_image, size: 60),
                    ),
                  ),
          ),
          const SizedBox(height: 18),
          Text(
            product['name']?.toString() ?? 'Tanpa nama',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            formatPrice(product['price']),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.deepOrange,
            ),
          ),
          const Divider(height: 28),
          Text('Stok: ${product['stock'] ?? 0}'),
          const SizedBox(height: 8),
          Text('Status: ${product['status'] ?? '-'}'),
          const SizedBox(height: 16),
          const Text(
            'Deskripsi Produk',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            product['description']?.toString().trim().isNotEmpty == true
                ? product['description'].toString()
                : 'Belum ada deskripsi produk.',
          ),
        ],
      ),
    );
  }
}

// =========================================================================

class EditProductScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  final String storeId;

  const EditProductScreen({
    super.key,
    required this.product,
    required this.storeId,
  });

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final lengthController = TextEditingController();
  final widthController = TextEditingController();
  final heightController = TextEditingController();
  final weightController = TextEditingController();

  final productService = ProductService();
  final picker = ImagePicker();

  List<Map<String, dynamic>> existingProductImages = [];
  List<dynamic> categories = [];
  String? categoryId;
  XFile? selectedImage;
  Uint8List? selectedImageBytes;
  final List<XFile> selectedAdditionalImages = [];
  final List<Uint8List> selectedAdditionalImageBytes = [];
  bool loading = true;
  bool saving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    nameController.text = widget.product['name']?.toString() ?? '';
    descriptionController.text =
        widget.product['description']?.toString() ?? '';
    priceController.text = (widget.product['price'] ?? '').toString();
    stockController.text = (widget.product['stock'] ?? '').toString();
    lengthController.text = (widget.product['length_cm'] ?? '').toString();
    widthController.text = (widget.product['width_cm'] ?? '').toString();
    heightController.text = (widget.product['height_cm'] ?? '').toString();
    weightController.text = (widget.product['weight_grams'] ?? '').toString();
    categoryId = widget.product['category_id']?.toString();

    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final result = await productService.getCategories();
      final savedImages = await productService.getProductImages(
        widget.product['id'].toString(),
      );

      if (!mounted) return;

      setState(() {
        existingProductImages = savedImages;
        categories = result;
        if (!categories.any(
          (category) => category['id'].toString() == categoryId,
        )) {
          categoryId = null;
        }
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Gagal memuat kategori: $e';
        loading = false;
      });
    }
  }

  Future<void> chooseImage() async {
    try {
      final images = await picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (images.isEmpty || !mounted) return;

      if (images.length > 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maksimal 10 foto produk.')),
        );
        return;
      }

      final bytes = await Future.wait(
        images.map((image) => image.readAsBytes()),
      );

      if (!mounted) return;

      setState(() {
        selectedImage = images.first;
        selectedImageBytes = bytes.first;
        selectedAdditionalImages
          ..clear()
          ..addAll(images.skip(1));
        selectedAdditionalImageBytes
          ..clear()
          ..addAll(bytes.skip(1));
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> saveChanges() async {
    final name = nameController.text.trim();
    final price = int.tryParse(priceController.text.trim());
    final stock = int.tryParse(stockController.text.trim());

    if (name.isEmpty ||
        price == null ||
        price <= 0 ||
        stock == null ||
        stock < 0) {
      setState(() {
        errorMessage = 'Periksa nama, harga, dan stok. Semua harus valid.';
      });
      return;
    }

    final length = double.tryParse(
      lengthController.text.trim().replaceAll(',', '.'),
    );
    final width = double.tryParse(
      widthController.text.trim().replaceAll(',', '.'),
    );
    final height = double.tryParse(
      heightController.text.trim().replaceAll(',', '.'),
    );
    final weight = int.tryParse(weightController.text.trim());

    if ((lengthController.text.trim().isNotEmpty &&
            (length == null || length <= 0)) ||
        (widthController.text.trim().isNotEmpty &&
            (width == null || width <= 0)) ||
        (heightController.text.trim().isNotEmpty &&
            (height == null || height <= 0)) ||
        (weightController.text.trim().isNotEmpty &&
            (weight == null || weight < 1 || weight > 50000))) {
      setState(() {
        errorMessage =
            'Dimensi harus lebih dari 0 dan berat maksimal 50.000 gram.';
      });
      return;
    }

    setState(() {
      saving = true;
      errorMessage = null;
    });

    try {
      String? newImageUrl;

      if (selectedImage != null) {
        newImageUrl = await productService.uploadProductImage(
          storeId: widget.storeId,
          image: selectedImage!,
        );
      }

      await productService.updateSellerProduct(
        productId: widget.product['id'].toString(),
        storeId: widget.storeId,
        name: name,
        price: price,
        stock: stock,
        description: descriptionController.text,
        categoryId: categoryId,
        imageUrl: newImageUrl,
        lengthCm: length,
        widthCm: width,
        heightCm: height,
        weightGrams: weight,
      );

      if (selectedAdditionalImages.isNotEmpty) {
        await productService.uploadAdditionalProductImages(
          productId: widget.product['id'].toString(),
          storeId: widget.storeId,
          images: selectedAdditionalImages,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk berhasil diperbarui.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Gagal memperbarui produk: $e';
        saving = false;
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    lengthController.dispose();
    widthController.dispose();
    heightController.dispose();
    weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Produk')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Produk')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Nama produk *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi produk',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga (Rupiah) *',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: stockController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Stok *',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Informasi Pengiriman (Opsional)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: lengthController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Panjang (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: widthController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Lebar (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: heightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Tinggi (cm)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: weightController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Berat (gram, maksimal 50.000)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: categoryId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategori produk',
              border: OutlineInputBorder(),
            ),
            items: categories.map((category) {
              return DropdownMenuItem<String>(
                value: category['id'].toString(),
                child: Text(category['name'].toString()),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => categoryId = value);
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'Foto Produk (Maksimal 10)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (selectedImageBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                selectedImageBytes!,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else if ((widget.product['image_url'] ?? '').toString().isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                widget.product['image_url'].toString(),
                height: 190,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  height: 100,
                  child: Icon(Icons.broken_image),
                ),
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: saving ? null : chooseImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Ganti Foto / Tambah Foto'),
          ),
          if (existingProductImages.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Foto tambahan tersimpan'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: existingProductImages.map((photo) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    photo['image_url'].toString(),
                    width: 85,
                    height: 85,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(
                      width: 85,
                      height: 85,
                      child: Icon(Icons.broken_image),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (selectedAdditionalImageBytes.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Foto tambahan baru'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: selectedAdditionalImageBytes.map((bytes) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    bytes,
                    width: 85,
                    height: 85,
                    fit: BoxFit.cover,
                  ),
                );
              }).toList(),
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: saving ? null : saveChanges,
            child: saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan Perubahan'),
          ),
        ],
      ),
    );
  }
}
