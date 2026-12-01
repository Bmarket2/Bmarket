# BMarket — Full Starter Project

Paket ini berisi:
- `bmarket_app/`: aplikasi Flutter pembeli + penjual (satu akun, dua peran).
- `bmarket_admin/`: dashboard admin Flutter Web terpisah.
- `supabase/schema.sql`: skema awal database dan kebijakan RLS.
- `docs/SETUP.md`: panduan konfigurasi.

## Penting
Ini adalah **starter aplikasi lengkap untuk dikembangkan dan diuji**, bukan layanan marketplace produksi yang sudah terhubung ke akun Supabase/payment gateway milik Anda. Kredensial Supabase, akun merchant payment gateway, kurir, dan konfigurasi deployment harus diisi sendiri dan diuji. Jangan pernah memasukkan `service_role` key ke aplikasi Flutter.

Mulai dari `docs/SETUP.md`.
