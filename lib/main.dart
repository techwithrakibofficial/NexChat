import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/auth/supabase_config.dart';
import 'core/auth/secure_session_storage.dart';
import 'features/auth/account_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'core/design_system/glass.dart';
import 'data/store.dart';
import 'features/chat/cloud_home_screen.dart';

final store = LocalStore();
final recoveryRequired = ValueNotifier<bool>(false);
String? authStartupError;
final lightProvider = StateProvider<bool>((ref) => false);
final reduceProvider = StateProvider<bool>((ref) => false);
final banglaProvider = StateProvider<bool>((ref) => false);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await store.open();
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.publishableKey,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          localStorage: const SecureSessionStorage(),
        ),
      );
      Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          recoveryRequired.value = true;
        }
      }, onError: (Object _) {});
    } catch (_) {
      authStartupError =
          'Account services could not start. Check your internet connection and restart NexChat.';
    }
    final light = await store.setting('light') == 'true';
    final reduced = await store.setting('reduced') == 'true';
    final bangla = await store.setting('bangla') == 'true';
    runApp(
      ProviderScope(
        overrides: [
          lightProvider.overrideWith((ref) => light),
          reduceProvider.overrideWith((ref) => reduced),
          banglaProvider.overrideWith((ref) => bangla),
        ],
        child: const NexChat(),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'NexChat could not open local storage. Free some device space and restart the app.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NexChat extends ConsumerWidget {
  const NexChat({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final light = ref.watch(lightProvider);
    return MaterialApp(
      title: 'NexChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: light ? Brightness.light : Brightness.dark,
        scaffoldBackgroundColor: light
            ? const Color(0xFFF0F2FA)
            : Palette.background,
        colorSchemeSeed: Palette.violet,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: light
              ? Colors.white70
              : Colors.white.withValues(alpha: .05),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: recoveryRequired,
        builder: (context, recovery, _) => recovery
            ? ResetPasswordScreen(
                onComplete: () => recoveryRequired.value = false,
              )
            : child!,
      ),
      home: const AccountEntry(),
    );
  }
}

class AccountEntry extends StatefulWidget {
  const AccountEntry({super.key});

  @override
  State<AccountEntry> createState() => _AccountEntryState();
}

class _AccountEntryState extends State<AccountEntry> {
  StreamSubscription<AuthState>? subscription;

  @override
  void initState() {
    super.initState();
    if (authStartupError == null) {
      subscription = Supabase.instance.client.auth.onAuthStateChange.listen(
        (_) {
          if (mounted) setState(() {});
        },
        onError: (Object _) {
          if (mounted) setState(() {});
        },
      );
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (authStartupError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account unavailable')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(authStartupError!),
          ),
        ),
      );
    }
    final user = Supabase.instance.client.auth.currentUser;
    return user == null ? const AccountScreen() : const CloudHomeScreen();
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ListTile(
          leading: const Icon(Icons.manage_accounts_outlined),
          title: const Text('My account'),
          subtitle: const Text('Sign in, verification and sign out'),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AccountScreen()),
          ),
        ),
        GlassCard(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Light appearance'),
                value: ref.watch(lightProvider),
                onChanged: (v) {
                  ref.read(lightProvider.notifier).state = v;
                  store.set('light', '$v');
                },
              ),
              SwitchListTile(
                title: const Text('Reduce effects'),
                subtitle: const Text(
                  'Disable glass blur on conversation cards',
                ),
                value: ref.watch(reduceProvider),
                onChanged: (v) {
                  ref.read(reduceProvider.notifier).state = v;
                  store.set('reduced', '$v');
                },
              ),
              SwitchListTile(
                title: const Text('বাংলা'),
                subtitle: const Text('Welcome and navigation language'),
                value: ref.watch(banglaProvider),
                onChanged: (v) {
                  ref.read(banglaProvider.notifier).state = v;
                  store.set('bangla', '$v');
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NexChat 0.1.0',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text(
                'Phase 1 • Offline demo\n\nSupabase email accounts are connected. Online messaging, delivery receipts, calls, cloud uploads and end-to-end encryption are not enabled. Do not use this sandbox for sensitive information.\n\nDeveloper: Rakib Chowdhury',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
