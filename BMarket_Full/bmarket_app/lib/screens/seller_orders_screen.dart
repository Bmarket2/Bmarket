import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  String? error;
  List<Map<String, dynamic>> orders = [];

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final result = await supabase.rpc('bmarket_seller_get_orders');
      final data = result as List<dynamic>;

      orders = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          loading = false;
        });
      }
    }
  }

  String rupiah(dynamic value) {
    final number = int.tryParse(value.toString()) ?? 0;
    return 'Rp${number.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
        )}';
  }

  String statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu pembayaran';
      case 'paid':
        return 'Pembayaran berhasil';
      case 'processing':
        return 'Sedang diproses';
      case 'shipped':
        return 'Sedang dikirim';
      case 'completed':
        return 'Pesanan selesai';
      case 'cancelled':
        return 'Pesanan dibatalkan';
      default:
        return status;
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'paid':
        return Colors.green;
      case 'processing':
        return Colors.blue;
      case 'shipped':
        return Colors.indigo;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String nextStatus(String status) {
    switch (status) {
      case 'paid':
        return 'processing';
      case 'processing':
        return '';
      case 'shipped':
        return 'completed';
      default:
        return '';
    }
  }

  String actionLabel(String status) {
    switch (status) {
      case 'paid':
        return 'Proses Pesanan';
      case 'processing':
        return 'Tandai Dikirim';
      case 'shipped':
        return 'Tandai Selesai';
      default:
        return '';
    }
  }

  Future<void> updateStatus(String orderId, String newStatus) async {
    try {
      await supabase.rpc(
        'bmarket_seller_update_order_status',
        params: {
          'p_order_id': orderId,
          'p_new_status': newStatus,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status: ${statusLabel(newStatus)}')),
      );

      await loadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status: $e')),
      );
    }
  }

  Future<void> confirmUpdate(
    Map<String, dynamic> order,
    String newStatus,
  ) async {
    final isCancel = newStatus == 'cancelled';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCancel ? 'Batalkan pesanan?' : 'Ubah status pesanan?'),
        content: Text(
          isCancel
              ? 'Apakah Anda yakin ingin membatalkan pesanan ini?'
              : 'Ubah status menjadi "${statusLabel(newStatus)}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, lanjutkan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await updateStatus(order['id'].toString(), newStatus);
    }
  }

  Future<void> sellerCancelOrder(Map<String, dynamic> order) async {
    final noteController = TextEditingController();
    String reason = 'stok_kosong';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Batalkan Pesanan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: reason,
                  decoration: const InputDecoration(
                    labelText: 'Alasan pembatalan',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'stok_kosong',
                      child: Text('Stok kosong'),
                    ),
                    DropdownMenuItem(
                      value: 'stok_tidak_update',
                      child: Text('Stok tidak diperbarui'),
                    ),
                    DropdownMenuItem(
                      value: 'produk_rusak',
                      child: Text('Produk rusak'),
                    ),
                    DropdownMenuItem(
                      value: 'kendala_operasional',
                      child: Text('Kendala operasional'),
                    ),
                    DropdownMenuItem(
                      value: 'force_majeure',
                      child: Text('Keadaan darurat'),
                    ),
                    DropdownMenuItem(
                      value: 'lainnya',
                      child: Text('Alasan lainnya'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => reason = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan tambahan (opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pembatalan karena stok kosong atau stok tidak '
                  'diperbarui akan dicatat untuk evaluasi toko.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Kembali'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Konfirmasi Pembatalan'),
            ),
          ],
        ),
      ),
    );

    if (result != true) {
      noteController.dispose();
      return;
    }

    try {
      await supabase.rpc(
        'bmarket_seller_cancel_order',
        params: {
          'p_order_id': order['id'].toString(),
          'p_reason': reason,
          'p_note': noteController.text.trim(),
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan berhasil dibatalkan')),
      );
      await loadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membatalkan pesanan: $e')),
      );
    } finally {
      noteController.dispose();
    }
  }

  Future<void> decideBuyerCancel(
    Map<String, dynamic> order,
    bool approve,
  ) async {
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          approve ? 'Setujui Pembatalan?' : 'Tolak Pembatalan?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              approve
                  ? 'Pesanan akan dibatalkan jika disetujui.'
                  : 'Pesanan tetap berjalan jika permintaan ditolak.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan untuk pembeli (opsional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(approve ? 'Setujui' : 'Tolak'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      noteController.dispose();
      return;
    }

    try {
      await supabase.rpc(
        'bmarket_seller_decide_cancel',
        params: {
          'p_order_id': order['id'].toString(),
          'p_approve': approve,
          'p_response_note': noteController.text.trim(),
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'Pembatalan disetujui' : 'Permintaan pembatalan ditolak',
          ),
        ),
      );
      await loadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses permintaan: $e')),
      );
    } finally {
      noteController.dispose();
    }
  }

  Future<void> inputShipping(Map<String, dynamic> order) async {
    final courierController = TextEditingController();
    final trackingController = TextEditingController();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Input Resi & Kirim Pesanan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: courierController,
                decoration: const InputDecoration(
                  labelText: 'Nama kurir',
                  hintText: 'JNE, J&T, SiCepat, dll.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: trackingController,
                decoration: const InputDecoration(
                  labelText: 'Nomor resi',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kirim'),
            ),
          ],
        ),
      );

      if (result != true) return;

      final courier = courierController.text.trim();
      final tracking = trackingController.text.trim();

      if (courier.isEmpty || tracking.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kurir dan nomor resi wajib diisi')),
        );
        return;
      }

      await supabase.rpc(
        'bmarket_seller_ship_order',
        params: {
          'p_order_id': order['id'].toString(),
          'p_courier': courier,
          'p_tracking_number': tracking,
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan berhasil dikirim')),
      );
      await loadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim pesanan: $e')),
      );
    } finally {
      courierController.dispose();
      trackingController.dispose();
    }
  }

  Widget orderCard(Map<String, dynamic> order) {
    final status = order['status']?.toString() ?? 'pending';
    final items = (order['items'] as List<dynamic>? ?? []);
    final next = nextStatus(status);
    final canCancel =
        (status == 'pending' || status == 'paid' || status == 'processing') &&
            order['cancel_request_status'] != 'requested';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pesanan #${order['id']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor(status).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel(status),
                style: TextStyle(
                  color: statusColor(status),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(height: 24),
            const Text('Penerima',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(order['recipient_name']?.toString() ?? '-'),
            const SizedBox(height: 8),
            const Text('Telepon',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(order['phone']?.toString() ?? '-'),
            const SizedBox(height: 8),
            const Text('Alamat pengiriman',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(order['shipping_address']?.toString() ?? '-'),
            if (status == 'shipped' || status == 'completed') ...[
              const SizedBox(height: 12),
              const Text('Kurir',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(order['shipping_courier']?.toString() ?? '-'),
              const SizedBox(height: 8),
              const Text('Nomor resi',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(order['tracking_number']?.toString() ?? '-'),
            ],
            const Divider(height: 24),
            const Text('Produk', style: TextStyle(fontWeight: FontWeight.bold)),
            if (items.isEmpty) const Text('Tidak ada detail produk'),
            ...items.map((item) {
              final product = Map<String, dynamic>.from(item as Map);
              final quantity =
                  int.tryParse(product['quantity'].toString()) ?? 0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product['product_name']?.toString() ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text('${rupiah(product['price'])} x $quantity'),
                        ],
                      ),
                    ),
                    Text(
                      rupiah(product['subtotal']),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Pesanan',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  rupiah(order['total_amount']),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (status == 'processing')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => inputShipping(order),
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: const Text('Input Resi & Kirim'),
                ),
              ),
            if (next.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => confirmUpdate(order, next),
                  icon: Icon(
                    status == 'paid'
                        ? Icons.inventory_2_outlined
                        : status == 'processing'
                            ? Icons.local_shipping_outlined
                            : Icons.check_circle_outline,
                  ),
                  label: Text(actionLabel(status)),
                ),
              ),
            if (order['cancel_request_status'] == 'requested') ...[
              const Divider(height: 24),
              const Text(
                'Permintaan Pembatalan dari Pembeli',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 8),
              Text('Alasan: ${order['cancel_reason'] ?? '-'}'),
              if ((order['cancel_note'] ?? '').toString().trim().isNotEmpty)
                Text('Catatan pembeli: ${order['cancel_note']}'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      onPressed: () => decideBuyerCancel(order, false),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => decideBuyerCancel(order, true),
                      child: const Text('Setujui'),
                    ),
                  ),
                ],
              ),
            ],
            if (canCancel)
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () => sellerCancelOrder(order),
                  icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                  label: const Text(
                    'Batalkan Pesanan',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pesanan'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 40),
                        const SizedBox(height: 12),
                        Text(error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadOrders,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : orders.isEmpty
                  ? RefreshIndicator(
                      onRefresh: loadOrders,
                      child: ListView(
                        children: const [
                          SizedBox(height: 180),
                          Center(
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: 12),
                          Center(child: Text('Belum ada pesanan masuk')),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadOrders,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: orders.length,
                        itemBuilder: (context, index) =>
                            orderCard(orders[index]),
                      ),
                    ),
    );
  }
}
