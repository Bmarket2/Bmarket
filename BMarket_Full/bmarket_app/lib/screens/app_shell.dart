import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_theme.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'auth_screens.dart';
import 'store_screens.dart';
import 'transaction_screens.dart';
import '../widgets/home_feed_strip.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  final List<Product> cart = [];
  Future<void> add(Product p) async {
    final db = Supabase.instance.client;
    final user = db.auth.currentUser;

    if (user != null && p.storeId != null) {
      final myStore = await db
          .from('bmarket_stores')
          .select('id')
          .eq('owner_id', user.id)
          .maybeSingle();

      if (myStore != null && myStore['id'].toString() == p.storeId.toString()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Anda tidak dapat membeli produk dari toko sendiri.'),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() => cart.add(p));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${p.name} ditambahkan ke keranjang')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Home(
          onAdd: add,
          onDetail: (p) => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      ProductDetailScreen(product: p, onAdd: () => add(p))))),
      const HomeFeedStrip(),
      const OrdersScreen(),
      CartScreen(
          items: cart,
          onCheckout: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => CheckoutScreen(items: cart)))),
      ProfileScreen(
          onOpenAuth: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const LoginScreen())),
          onSeller: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const SellerDashboardScreen()))),
    ];
    return Scaffold(
        body: SafeArea(child: pages[tab]),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (v) => setState(() => tab = v),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Beranda'),
              NavigationDestination(
                  icon: Icon(Icons.play_circle_outline), label: 'Feed'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
              NavigationDestination(
                  icon: Icon(Icons.shopping_cart_outlined), label: 'Keranjang'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline), label: 'Profil'),
            ]));
  }
}

class _Home extends StatefulWidget {
  final void Function(Product) onAdd;
  final void Function(Product) onDetail;

  const _Home({required this.onAdd, required this.onDetail});

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  late Future<List<Product>> productsFuture;
  late Future<List<dynamic>> categoriesFuture;
  final TextEditingController searchController = TextEditingController();
  String? selectedCategoryId;
  String? selectedCategoryName;

  @override
  void initState() {
    super.initState();
    productsFuture = ProductService().getProducts();
    categoriesFuture = ProductService().getCategories();
  }

  void loadProducts() {
    productsFuture = ProductService().getProducts(
      search: searchController.text,
      categoryId: selectedCategoryId,
    );
  }

  void searchProducts(String value) {
    searchController.text = value;
    setState(() {
      loadProducts();
    });
  }

  void selectCategory(String? id, String? name) {
    setState(() {
      selectedCategoryId = id;
      selectedCategoryName = name;
      loadProducts();
    });
  }

  void resetProducts() {
    searchController.clear();
    selectCategory(null, null);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  int _categoryOrder(String name) {
    final n = name.toLowerCase();

    if (n.contains('pakaian') || n.contains('fashion')) return 1;
    if (n.contains('sepatu') || n.contains('tas')) return 2;
    if (n.contains('handphone') ||
        n.contains('ponsel') ||
        n.contains('aksesoris') ||
        n.contains('elektronik')) return 3;
    if (n.contains('kecantikan')) return 4;
    if (n.contains('rumah')) return 5;
    if (n.contains('makanan')) return 6;
    if (n.contains('ibu') || n.contains('anak')) return 7;
    if (n.contains('olahraga')) return 8;
    if (n.contains('otomotif')) return 9;
    if (n.contains('hobi')) return 10;

    return 99;
  }

  IconData _categoryIcon(String name) {
    final n = name.toLowerCase();

    if (n.contains('pakaian') || n.contains('fashion')) {
      return LucideIcons.shirt;
    }
    if (n.contains('sepatu')) return LucideIcons.footprints;
    if (n.contains('tas')) return LucideIcons.shoppingBag;
    if (n.contains('handphone') || n.contains('ponsel')) {
      return LucideIcons.smartphone;
    }
    if (n.contains('aksesoris') || n.contains('elektronik')) {
      return LucideIcons.headphones;
    }
    if (n.contains('komputer')) return LucideIcons.laptop;
    if (n.contains('kesehatan')) return LucideIcons.stethoscope;
    if (n.contains('kecantikan')) return LucideIcons.sparkles;
    if (n.contains('rumah')) return LucideIcons.house;
    if (n.contains('makanan')) return LucideIcons.utensils;
    if (n.contains('ibu') || n.contains('anak')) {
      return LucideIcons.baby;
    }
    if (n.contains('olahraga')) return LucideIcons.dumbbell;
    if (n.contains('otomotif')) return LucideIcons.carFront;
    if (n.contains('hobi')) return LucideIcons.gamepad2;

    return LucideIcons.grid3x3;
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shopping_bag, color: Colors.white),
              ),
              const SizedBox(width: 10),
              const Text(
                'BMarket',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.green,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: const Icon(Icons.notifications_none, size: 27),
              ),
            ]),
          ),
        ),

        // Pencarian
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: searchProducts,
              decoration: InputDecoration(
                hintText: 'Cari produk favoritmu',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => searchProducts(searchController.text),
                ),
              ),
            ),
          ),
        ),

        // Banner
        SliverToBoxAdapter(
          child: Container(
            height: 170,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [Color(0xFF078D32), Color(0xFF54D91D)],
              ),
            ),
            child: Row(children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Belanja Hemat,\nSetiap Hari!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Produk berkualitas dengan harga terbaik',
                      style: TextStyle(color: Colors.white),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'BELANJA SEKARANG  →',
                      style: TextStyle(
                        color: AppTheme.darkGreen,
                        fontWeight: FontWeight.bold,
                        backgroundColor: Color(0xFFFFFE500),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.shopping_cart, size: 76, color: Colors.white),
            ]),
          ),
        ),

        // Kategori Supabase
        SliverToBoxAdapter(
          child: SizedBox(
            height: 100,
            child: FutureBuilder<List<dynamic>>(
              future: categoriesFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          categoriesFuture = ProductService().getCategories();
                        });
                      },
                      child: const Text('Kategori gagal dimuat - coba lagi'),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final categories = [...(snapshot.data ?? [])]
                  ..sort((a, b) => _categoryOrder(
                        a['name'].toString(),
                      ).compareTo(
                        _categoryOrder(b['name'].toString()),
                      ));

                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: [
                    _Cat(
                      Icons.apps,
                      'Semua',
                      selected: selectedCategoryId == null,
                      onTap: () => selectCategory(null, null),
                    ),
                    ...categories.map((category) {
                      final id = category['id'].toString();
                      final name = category['name'].toString();
                      final icon = _categoryIcon(name);

                      return _Cat(
                        icon,
                        name,
                        selected: selectedCategoryId == id,
                        onTap: () => selectCategory(id, name),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ),

        // Daftar produk dari Supabase
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FutureBuilder<List<Product>>(
              future: productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 240,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (snapshot.hasError) {
                  return SizedBox(
                    height: 240,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Produk gagal dimuat dari server.'),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                productsFuture = ProductService().getProducts(
                                  search: searchController.text,
                                );
                              });
                            },
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final products = snapshot.data ?? <Product>[];

                if (products.isEmpty) {
                  return SizedBox(
                    height: 200,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Produk tidak ditemukan.'),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: resetProducts,
                            child: const Text('Tampilkan semua produk'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: .72,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ProductTile(
                      p: product,
                      onTap: () => widget.onDetail(product),
                      onAdd: () => widget.onAdd(product),
                    );
                  },
                );
              },
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ]);
}

class _Cat extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Cat(
    this.icon,
    this.label, {
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext c) => SizedBox(
        width: 82,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.green.withValues(alpha: 0.12)
                    : Colors.white,
                shape: BoxShape.circle,
                border: selected
                    ? Border.all(color: AppTheme.green, width: 2)
                    : null,
              ),
              child: Icon(icon, color: AppTheme.green, size: 30),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                color: selected ? AppTheme.green : null,
              ),
            ),
          ]),
        ),
      );
}

class _ProductTile extends StatelessWidget {
  final Product p;
  final VoidCallback onTap, onAdd;
  const _ProductTile(
      {required this.p, required this.onTap, required this.onAdd});
  @override
  Widget build(BuildContext c) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: onTap,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Image.network(p.image,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.image))),
            Padding(
                padding: const EdgeInsets.all(9),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 5),
                      Text(p.price,
                          style: const TextStyle(
                              color: Colors.red, fontWeight: FontWeight.w900)),
                      Row(children: [
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        const Text(' 4.8', style: TextStyle(fontSize: 11)),
                        const Spacer(),
                        IconButton(
                            onPressed: onAdd,
                            icon: const Icon(Icons.add_shopping_cart,
                                color: AppTheme.green))
                      ])
                    ]))
          ])));
}

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      body: GridView.count(
          crossAxisCount: 3,
          children: const [
            ('Elektronik', Icons.laptop),
            ('Fashion', Icons.checkroom),
            ('Rumah', Icons.home),
            ('Kecantikan', Icons.spa),
            ('Makanan', Icons.restaurant),
            ('Olahraga', Icons.fitness_center),
            ('Ibu & Anak', Icons.child_care),
            ('Otomotif', Icons.directions_car),
            ('Hobi', Icons.sports_esports)
          ]
              .map((e) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(e.$2, size: 38, color: AppTheme.green),
                        const SizedBox(height: 8),
                        Text(e.$1)
                      ]))
              .toList()));
}

class ProductDetailScreen extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  const ProductDetailScreen(
      {super.key, required this.product, required this.onAdd});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: ListView(children: [
        Image.network(product.image, height: 300, fit: BoxFit.cover),
        Padding(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.price,
                  style: const TextStyle(
                      fontSize: 25,
                      color: Colors.red,
                      fontWeight: FontWeight.bold)),
              Text(product.name,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('4.8 ★  |  Produk pilihan'),
              const Divider(height: 28),
              Text(product.description),
              const SizedBox(height: 24),
              FilledButton(
                  onPressed: onAdd, child: const Text('Tambah ke Keranjang'))
            ]))
      ]));
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: const Center(child: Text('Belum ada notifikasi.')));
}
