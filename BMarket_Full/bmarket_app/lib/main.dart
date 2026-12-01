import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screens.dart';

final GlobalKey<NavigatorState> appNavigatorKey =
    GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.configured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
  }

  runApp(const BMarketApp());
}

class BMarketApp extends StatefulWidget {
  const BMarketApp({super.key});

  @override
  State<BMarketApp> createState() => _BMarketAppState();
}

class _BMarketAppState extends State<BMarketApp> {
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();

    if (Supabase.instance.isInitialized) {
      _authSubscription =
          Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final navigator = appNavigatorKey.currentState;
            if (navigator == null) return;

            navigator.pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => ResetPasswordScreen(
                  onCompleted: () {
                    appNavigatorKey.currentState?.pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => LoginScreen(
                          onLoggedIn: _goToHome,
                        ),
                      ),
                    );
                  },
                ),
              ),
              (route) => false,
            );
          });
        }
      });
    }
  }

  void _goToHome() {
    appNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppShell()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'BMarket',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AppShell(),
    );
  }
}
