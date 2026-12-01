# Panduan menjalankan BMarket

## 1. Persyaratan
- Flutter SDK stabil
- Android Studio / Android SDK untuk build Android
- Akun Supabase
- Git (opsional)

## 2. Jalankan aplikasi utama
```bash
cd bmarket_app
flutter pub get
flutter run
```

## 3. Jalankan dashboard admin (web)
```bash
cd bmarket_admin
flutter pub get
flutter run -d chrome
```
Dashboard admin adalah proyek terpisah. Untuk deployment, gunakan domain/admin hosting tersendiri dan aktifkan autentikasi serta pembatasan akses.

## 4. Siapkan Supabase
1. Buat project di https://supabase.com.
2. Buka SQL Editor.
3. Jalankan isi `supabase/schema.sql`.
4. Salin Project URL dan anon/public key.
5. Isi `lib/core/config/supabase_config.dart` pada kedua proyek.
6. Aktifkan Email provider di Supabase Authentication.
7. Periksa kebijakan RLS dan uji dengan dua akun berbeda (pembeli/penjual) sebelum rilis.

## 5. Payment gateway
Halaman checkout sudah menyediakan pilihan metode pembayaran contoh. Transaksi nyata membutuhkan payment gateway dan backend/Edge Function untuk membuat invoice, menerima webhook, memverifikasi signature, serta mengubah status pembayaran. Jangan menganggap pilihan metode pada UI berarti pembayaran sudah aktif.

## 6. Pengiriman
Pelacakan pada starter menggunakan status pesanan contoh. Integrasi kurir memerlukan akun/API penyedia logistik dan webhook status pengiriman.

## 7. Build APK
```bash
flutter build apk --release
```

## 8. Catatan fitur
- Login, daftar, reset password: kerangka integrasi Supabase Auth.
- Katalog, kategori, keranjang, alamat, pesanan: UI dan model/service awal.
- Penjual: dashboard dan pengelolaan produk awal.
- Admin: dashboard terpisah dengan layar ringkasan awal.
- Saldo, pencairan, refund, komplain, multi-seller split order, payment gateway, dan integrasi kurir perlu implementasi backend serta pengujian keamanan sebelum digunakan dengan uang sungguhan.
