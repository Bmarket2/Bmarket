
import 'package:flutter/material.dart';

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  static const methods = [
    {
      'name': 'Transfer Bank (VA)',
      'detail': 'Pembayaran melalui virtual account bank',
      'icon': Icons.account_balance,
    },
    {
      'name': 'QRIS',
      'detail': 'Pembayaran menggunakan kode QR',
      'icon': Icons.qr_code_2,
    },
    {
      'name': 'DANA',
      'detail': 'Pembayaran melalui DANA',
      'icon': Icons.account_balance_wallet_outlined,
    },
    {
      'name': 'OVO',
      'detail': 'Pembayaran melalui OVO',
      'icon': Icons.wallet_outlined,
    },
    {
      'name': 'GoPay',
      'detail': 'Pembayaran melalui GoPay',
      'icon': Icons.payment,
    },
    {
      'name': 'ShopeePay',
      'detail': 'Pembayaran melalui ShopeePay',
      'icon': Icons.shopping_bag_outlined,
    },
    {
      'name': 'COD Bayar di Tempat',
      'detail': 'Pembayaran saat pesanan diterima',
      'icon': Icons.local_shipping_outlined,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Metode Pembayaran'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pilihan Pembayaran',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Berikut pilihan pembayaran yang tersedia pada simulasi Checkout BMarket.',
          ),
          const SizedBox(height: 16),
          for (final method in methods)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  method['icon'] as IconData,
                  size: 28,
                ),
                title: Text(
                  method['name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(method['detail'] as String),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Catatan: Transaksi pembayaran sungguhan belum diaktifkan.',
            style: TextStyle(color: Colors.orange),
          ),
        ],
      ),
    );
  }
}
