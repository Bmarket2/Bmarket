import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoggedIn;

  const LoginScreen({super.key, this.onLoggedIn});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final email = TextEditingController(), pass = TextEditingController();
  bool busy = false;
  String message = '';
  Future<void> go() async {
    setState(() => busy = true);
    try {
      await AuthService().signIn(email.text.trim(), pass.text);
      if (mounted) {
        if (widget.onLoggedIn != null) {
          widget.onLoggedIn!();
        } else {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      setState(() => message = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(
        leading: widget.onLoggedIn == null
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali ke Beranda',
                onPressed: widget.onLoggedIn,
              ),
      ),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.shopping_bag, color: AppTheme.green, size: 70),
        const Text('BMarket',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: AppTheme.green)),
        const SizedBox(height: 24),
        const Text('Login ke Akun Anda',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        TextField(
            controller: email,
            decoration: const InputDecoration(
                labelText: 'Email', prefixIcon: Icon(Icons.email))),
        const SizedBox(height: 12),
        TextField(
            controller: pass,
            obscureText: true,
            decoration: const InputDecoration(
                labelText: 'Password', prefixIcon: Icon(Icons.lock))),
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => Navigator.push(
                    c, MaterialPageRoute(builder: (_) => const ForgotScreen())),
                child: const Text('Lupa Password?'))),
        if (message.isNotEmpty)
          Text(message, style: const TextStyle(color: Colors.red)),
        FilledButton(
            onPressed: busy ? null : go,
            child: Text(busy ? 'Memproses...' : 'Masuk')),
        TextButton(
            onPressed: () => Navigator.push(
                c, MaterialPageRoute(builder: (_) => const RegisterScreen())),
            child: const Text('Belum punya akun? Daftar'))
      ]));
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      pass = TextEditingController();
  String message = '';
  Future<void> go() async {
    try {
      await AuthService().signUp(
        name.text.trim(),
        email.text.trim(),
        phone.text.trim(),
        pass.text,
      );
      setState(() => message =
          'Pendaftaran berhasil. Periksa email jika verifikasi diaktifkan.');
    } catch (e) {
      setState(() => message = e.toString());
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        for (final x in [
          (name, 'Nama lengkap'),
          (email, 'Email'),
          (phone, 'Nomor HP'),
          (pass, 'Password')
        ])
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                  controller: x.$1,
                  obscureText: x.$2 == 'Password',
                  decoration: InputDecoration(labelText: x.$2))),
        if (message.isNotEmpty) Text(message),
        FilledButton(onPressed: go, child: const Text('Daftar'))
      ]));
}

class ForgotScreen extends StatelessWidget {
  const ForgotScreen({super.key});

  @override
  Widget build(BuildContext c) {
    final email = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: email,
              decoration: const InputDecoration(
                labelText: 'Email akun',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                try {
                  await AuthService().resetPassword(email.text);
                  if (!c.mounted) return;
                  ScaffoldMessenger.of(c).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Tautan pemulihan dikirim jika email terdaftar.',
                      ),
                    ),
                  );
                } catch (x) {
                  if (!c.mounted) return;
                  ScaffoldMessenger.of(c).showSnackBar(
                    SnackBar(content: Text(x.toString())),
                  );
                }
              },
              child: const Text('Kirim tautan pemulihan'),
            ),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends StatefulWidget {
  final VoidCallback onCompleted;

  const ResetPasswordScreen({
    super.key,
    required this.onCompleted,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool busy = false;
  String message = '';

  @override
  void dispose() {
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> savePassword() async {
    if (password.text.length < 6) {
      setState(() => message = 'Password minimal 6 karakter.');
      return;
    }

    if (password.text != confirmPassword.text) {
      setState(() => message = 'Konfirmasi password tidak sama.');
      return;
    }

    setState(() {
      busy = true;
      message = '';
    });

    try {
      await AuthService().updatePassword(password.text);
      await AuthService().signOut();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password berhasil diperbarui. Silakan login.')),
      );

      widget.onCompleted();
    } catch (e) {
      if (mounted) {
        setState(() => message = e.toString());
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Password Baru')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.lock_reset, size: 70, color: AppTheme.green),
          const SizedBox(height: 20),
          const Text(
            'Masukkan password baru untuk akun BMarket Anda.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password baru'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: confirmPassword,
            obscureText: true,
            decoration:
                const InputDecoration(labelText: 'Ulangi password baru'),
          ),
          const SizedBox(height: 16),
          if (message.isNotEmpty)
            Text(message, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed: busy ? null : savePassword,
            child: Text(busy ? 'Menyimpan...' : 'Simpan Password Baru'),
          ),
        ],
      ),
    );
  }
}
