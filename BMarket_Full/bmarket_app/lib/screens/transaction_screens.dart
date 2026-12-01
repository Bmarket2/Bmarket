import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../core/theme/app_theme.dart';

class CartScreen extends StatelessWidget {
  final List<Product> items;
  final VoidCallback onCheckout;
  const CartScreen({super.key, required this.items, required this.onCheckout});
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: Text('Keranjang (${items.length})')),
      body: items.isEmpty
          ? const Center(child: Text('Keranjang masih kosong'))
          : Column(children: [
              Expanded(
                  child: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) => ListTile(
                          leading: Image.network(items[i].image,
                              width: 55, fit: BoxFit.cover),
                          title: Text(items[i].name),
                          subtitle: Text(items[i].price)))),
              Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                      onPressed: onCheckout, child: const Text('Checkout')))
            ]));
}

class CheckoutScreen extends StatefulWidget {
  final List<Product> items;
  const CheckoutScreen({super.key, required this.items});
  @override
  State<CheckoutScreen> createState() => _CheckoutState();
}

class _CheckoutState extends State<CheckoutScreen> {
  String method = 'Transfer Bank (VA)';
  final recipient = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  bool loading = false;

  int get total => widget.items.fold(0,
      (sum, p) => sum + int.parse(p.price.replaceAll(RegExp(r'[^0-9]'), '')));

  @override
  void dispose() {
    recipient.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> createOrder() async {
    if (widget.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang masih kosong')),
      );
      return;
    }

    if (recipient.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi alamat pengiriman')),
      );
      return;
    }

    final db = Supabase.instance.client;
    if (db.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      final orderId = await db.rpc(
        'bmarket_checkout',
        params: {
          'p_recipient_name': recipient.text.trim(),
          'p_phone': phone.text.trim(),
          'p_shipping_address': address.text.trim(),
          'p_payment_method': method,
          'p_items': widget.items
              .map((p) => {
                    'product_id': p.id,
                    'quantity': 1,
                  })
              .toList(),
        },
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(
            orderId: orderId.toString(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checkout gagal: $e')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Alamat Pengiriman',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          TextField(
              controller: recipient,
              decoration: const InputDecoration(labelText: 'Nama penerima')),
          TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Nomor telepon')),
          TextField(
              controller: address,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Alamat lengkap')),
          const SizedBox(height: 20),
          const Text('Metode Pembayaran',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          for (final m in [
            'Transfer Bank (VA)',
            'QRIS',
            'DANA',
            'OVO',
            'GoPay',
            'ShopeePay',
            'COD Bayar di Tempat'
          ])
            RadioListTile<String>(
                value: m,
                groupValue: method,
                title: Text(m),
                onChanged: (v) => setState(() => method = v!)),
          const Divider(),
          ListTile(
              title: const Text('Total Pembayaran'),
              trailing: Text('Rp ${total.toString()}')),
          FilledButton(
              onPressed: loading ? null : createOrder,
              child: Text(loading ? 'Memproses...' : 'Buat Pesanan')),
        ]),
      );
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Future<List<dynamic>>? ordersFuture;

  @override
  void initState() {
    super.initState();
    ordersFuture = loadOrders();
  }

  Future<List<dynamic>> loadOrders() async {
    final db = Supabase.instance.client;
    final user = db.auth.currentUser;
    if (user == null) return [];

    final result = await db
        .from('bmarket_orders')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return List<dynamic>.from(result);
  }

  Future<void> refreshOrders() async {
    final future = loadOrders();
    setState(() => ordersFuture = future);
    await future;
  }

  String formatRupiah(dynamic value) {
    final n = int.tryParse(value.toString()) ?? 0;
    final digits = n.toString();
    final reversed = digits.split('').reversed.toList();
    final groups = <String>[];

    for (var i = 0; i < reversed.length; i += 3) {
      groups.add(reversed.skip(i).take(3).toList().reversed.join());
    }
    return 'Rp ${groups.reversed.join('.')}';
  }

  String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu pembayaran';
      case 'paid':
        return 'Pembayaran berhasil';
      case 'processing':
        return 'Pesanan diproses';
      case 'shipped':
        return 'Pesanan dikirim';
      case 'completed':
        return 'Pesanan selesai';
      case 'cancelled':
        return 'Pesanan dibatalkan';
      default:
        return status;
    }
  }

  IconData statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.payments_outlined;
      case 'paid':
        return Icons.check_circle_outline;
      case 'processing':
        return Icons.inventory_2_outlined;
      case 'shipped':
        return Icons.local_shipping_outlined;
      case 'completed':
        return Icons.task_alt;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.receipt_long;
    }
  }

  Future<void> requestCancel(Map<String, dynamic> order) async {
    String reason = 'berubah_pikiran';
    final noteController = TextEditingController();

    final reasons = <String, String>{
      'berubah_pikiran': 'Berubah pikiran',
      'salah_membeli': 'Salah membeli produk',
      'alamat_salah': 'Alamat pengiriman salah',
      'estimasi_terlalu_lama': 'Estimasi pengiriman terlalu lama',
      'lainnya': 'Alasan lainnya',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajukan Pembatalan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembatalan harus disetujui penjual.',
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: reason,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Alasan pembatalan',
                    border: OutlineInputBorder(),
                  ),
                  items: reasons.entries.map((e) {
                    return DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => reason = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan tambahan (opsional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kirim Permintaan'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) {
      noteController.dispose();
      return;
    }

    try {
      final result = await Supabase.instance.client.rpc(
        'bmarket_request_order_cancel',
        params: {
          'p_order_id': order['id'].toString(),
          'p_reason': reason,
          'p_note': noteController.text.trim().isEmpty
              ? null
              : noteController.text.trim(),
        },
      );

      noteController.dispose();

      if (!mounted) return;

      if (result is Map && result['success'] == false) {
        throw Exception(result['message'] ?? 'Permintaan gagal');
      }

      await refreshOrders();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan pembatalan berhasil dikirim.'),
        ),
      );
    } catch (e) {
      noteController.dispose();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengajukan pembatalan: $e')),
      );
    }
  }

  String cancelReasonLabel(String? reason) {
    switch (reason) {
      case 'berubah_pikiran':
        return 'Berubah pikiran';
      case 'salah_membeli':
        return 'Salah membeli produk';
      case 'alamat_salah':
        return 'Alamat pengiriman salah';
      case 'estimasi_terlalu_lama':
        return 'Estimasi pengiriman terlalu lama';
      case 'stok_kosong':
        return 'Stok kosong';
      case 'stok_tidak_update':
        return 'Stok tidak diperbarui';
      case 'produk_rusak':
        return 'Produk rusak';
      case 'kendala_operasional':
        return 'Kendala operasional';
      case 'force_majeure':
        return 'Keadaan darurat';
      case 'lainnya':
        return 'Alasan lainnya';
      default:
        return reason ?? '-';
    }
  }

  Widget cancellationInfo(Map<String, dynamic> order) {
    final requestStatus = order['cancel_request_status']?.toString();
    final sellerReason = order['seller_cancel_reason']?.toString();
    final buyerReason = order['cancel_reason']?.toString();

    if (sellerReason != null && sellerReason.isNotEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pembatalan oleh penjual',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Alasan: ${cancelReasonLabel(sellerReason)}'),
            if ((order['seller_cancel_note'] ?? '').toString().isNotEmpty)
              Text('Catatan: ${order['seller_cancel_note']}'),
          ],
        ),
      );
    }

    if (requestStatus == null || requestStatus.isEmpty) {
      return const SizedBox.shrink();
    }

    String label;
    Color color;

    switch (requestStatus) {
      case 'requested':
        label = 'Menunggu persetujuan penjual';
        color = Colors.orange;
        break;
      case 'approved':
        label = 'Pembatalan disetujui';
        color = AppTheme.green;
        break;
      case 'rejected':
        label = 'Pembatalan ditolak penjual';
        color = Colors.red;
        break;
      default:
        label = requestStatus;
        color = Colors.grey;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
              )),
          Text('Alasan: ${cancelReasonLabel(buyerReason)}'),
          if ((order['cancel_note'] ?? '').toString().isNotEmpty)
            Text('Catatan: ${order['cancel_note']}'),
          if ((order['cancel_response_note'] ?? '').toString().isNotEmpty)
            Text('Respons penjual: ${order['cancel_response_note']}'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Saya'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Gagal memuat pesanan: ${snapshot.error}'),
              ),
            );
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 70),
                  SizedBox(height: 12),
                  Text('Belum ada pesanan'),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshOrders,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final status = order['status']?.toString() ?? 'pending';
                final orderId = order['id'].toString();
                final createdAt = order['created_at']?.toString() ?? '';
                final cancelRequest =
                    order['cancel_request_status']?.toString();
                final canCancel = [
                      'pending',
                      'paid',
                      'processing',
                    ].contains(status.toLowerCase()) &&
                    cancelRequest != 'requested' &&
                    cancelRequest != 'approved';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: Icon(
                      statusIcon(status),
                      color: AppTheme.green,
                    ),
                    title: Text(
                      statusLabel(status),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Pesanan $orderId\n'
                      '${createdAt.isNotEmpty ? createdAt.replaceAll('T', ' ').split('.').first : '-'}',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Penerima: ${order['recipient_name'] ?? '-'}',
                            ),
                            Text(
                              'Telepon: ${order['phone'] ?? '-'}',
                            ),
                            Text(
                              'Alamat: ${order['shipping_address'] ?? '-'}',
                            ),
                            Text(
                              'Pembayaran: ${order['payment_method'] ?? 'Pesanan lama / belum tersedia'}',
                            ),
                            const Divider(),
                            FutureBuilder<List<dynamic>>(
                              future: Supabase.instance.client
                                  .from('bmarket_order_items')
                                  .select()
                                  .eq('order_id', orderId),
                              builder: (context, itemSnapshot) {
                                if (itemSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }

                                if (itemSnapshot.hasError) {
                                  return Text(
                                    'Gagal memuat detail produk: '
                                    '${itemSnapshot.error}',
                                  );
                                }

                                final items = itemSnapshot.data ?? [];

                                if (items.isEmpty) {
                                  return const Text(
                                    'Detail produk tidak tersedia',
                                  );
                                }

                                return Column(
                                  children: items.map((item) {
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        item['product_name']?.toString() ?? '-',
                                      ),
                                      subtitle: Text(
                                        'Jumlah: ${item['quantity']}',
                                      ),
                                      trailing: Text(
                                        formatRupiah(item['subtotal']),
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                            const Divider(),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Total Pembayaran',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: Text(
                                formatRupiah(order['total_amount']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            cancellationInfo(order),
                            if (canCancel) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                  ),
                                  label: const Text(
                                    'Ajukan Pembatalan',
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                  onPressed: () => requestCancel(order),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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

class OrderTrackingScreen extends StatefulWidget {
  final String? orderId;

  const OrderTrackingScreen({super.key, this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  late Future<Map<String, dynamic>> orderFuture;

  @override
  void initState() {
    super.initState();
    orderFuture = loadOrder();
  }

  Future<Map<String, dynamic>> loadOrder() async {
    if (widget.orderId == null || widget.orderId!.isEmpty) {
      throw Exception('Nomor pesanan tidak tersedia.');
    }

    final result = await Supabase.instance.client
        .from('bmarket_orders')
        .select()
        .eq('id', widget.orderId!)
        .single();

    return Map<String, dynamic>.from(result);
  }

  Future<void> refreshOrder() async {
    final future = loadOrder();
    setState(() => orderFuture = future);
    await future;
  }

  String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu pembayaran';
      case 'paid':
        return 'Pembayaran berhasil';
      case 'processing':
        return 'Pesanan diproses';
      case 'shipped':
        return 'Pesanan dikirim';
      case 'completed':
        return 'Pesanan selesai';
      case 'cancelled':
        return 'Pesanan dibatalkan';
      default:
        return status;
    }
  }

  static const steps = [
    'Menunggu pembayaran',
    'Pembayaran berhasil',
    'Pesanan diproses',
    'Pesanan dikirim',
    'Pesanan selesai',
  ];

  int statusIndex(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0;
      case 'paid':
        return 1;
      case 'processing':
        return 2;
      case 'shipped':
        return 3;
      case 'completed':
        return 4;
      default:
        return -1;
    }
  }

  String formatRupiah(dynamic value) {
    final n = int.tryParse(value.toString()) ?? 0;
    final digits = n.toString();
    final reversed = digits.split('').reversed.toList();
    final groups = <String>[];

    for (var i = 0; i < reversed.length; i += 3) {
      groups.add(reversed.skip(i).take(3).toList().reversed.join());
    }

    return 'Rp ${groups.reversed.join('.')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
        actions: [
          IconButton(
            onPressed: refreshOrder,
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui status',
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Gagal memuat pesanan: ${snapshot.error}'),
              ),
            );
          }

          final order = snapshot.data!;
          final status = order['status']?.toString() ?? 'pending';
          final index = statusIndex(status);

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: status.toLowerCase() == 'cancelled'
                      ? Colors.red
                      : AppTheme.green,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Icon(
                      status.toLowerCase() == 'cancelled'
                          ? Icons.cancel_outlined
                          : Icons.receipt_long,
                      color: Colors.white,
                      size: 45,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      statusLabel(status),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pesanan #${order['id']}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Informasi Pesanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Nama penerima'),
                subtitle: Text(order['recipient_name'] ?? '-'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Alamat pengiriman'),
                subtitle: Text(order['shipping_address'] ?? '-'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Metode pembayaran'),
                subtitle: Text(order['payment_method'] ?? 'Belum tersedia'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Total pembayaran'),
                trailing: Text(
                  formatRupiah(order['total_amount']),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              const Text(
                'Pelacakan Pesanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (status.toLowerCase() == 'cancelled')
                const ListTile(
                  leading: Icon(Icons.cancel, color: Colors.red, size: 30),
                  title: Text('Pesanan dibatalkan'),
                  subtitle: Text('Pesanan ini tidak dilanjutkan.'),
                )
              else if (index >= 0)
                ...List.generate(steps.length, (i) {
                  final active = i <= index;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      active
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: active ? AppTheme.green : Colors.grey,
                      size: 27,
                    ),
                    title: Text(
                      steps[i],
                      style: TextStyle(
                        fontWeight:
                            i == index ? FontWeight.bold : FontWeight.normal,
                        color: active ? null : Colors.grey,
                      ),
                    ),
                  );
                })
              else
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(statusLabel(status)),
                  subtitle: const Text('Status belum dikenali aplikasi.'),
                ),
              const Divider(),
              const Text(
                'Informasi Pengiriman',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kurir'),
                subtitle: Text(order['shipping_courier'] ?? 'Belum tersedia'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Nomor resi'),
                subtitle: Text(order['tracking_number'] ?? 'Belum tersedia'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: refreshOrder,
                icon: const Icon(Icons.refresh),
                label: const Text('Perbarui status pesanan'),
              ),
            ],
          );
        },
      ),
    );
  }
}
