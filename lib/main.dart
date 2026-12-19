import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'core/config.dart';
import 'core/l10n/strings.dart';
import 'core/theme.dart';
import 'core/widgets/common.dart';
import 'features/auth/auth_pages.dart';
import 'features/auth/setup_page.dart';
import 'features/shell/root_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  var url = AppConfig.supabaseUrl;
  var key = AppConfig.supabaseAnonKey;
  if (url.isEmpty) url = prefs.getString(AppConfig.prefUrl) ?? '';
  if (key.isEmpty) key = prefs.getString(AppConfig.prefKey) ?? '';

  var ready = false;
  if (url.isNotEmpty && key.isNotEmpty) {
    try {
      await Supabase.initialize(url: url, anonKey: key);
      ready = true;
    } catch (_) {
      ready = false;
    }
  }
  runApp(FadfadaRoot(prefs: prefs, initialized: ready));
}

class FadfadaRoot extends StatefulWidget {
  const FadfadaRoot({super.key, required this.prefs, required this.initialized});

  final SharedPreferences prefs;
  final bool initialized;

  @override
  State<FadfadaRoot> createState() => _FadfadaRootState();
}

class _FadfadaRootState extends State<FadfadaRoot> {
  late bool _ready = widget.initialized;

  Future<void> _configure(String url, String key) async {
    await widget.prefs.setString(AppConfig.prefUrl, url);
    await widget.prefs.setString(AppConfig.prefKey, key);
    await Supabase.initialize(url: url, anonKey: key);
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Fadfada',
        theme: AppTheme.dark(),
        home: SetupPage(onSubmit: _configure),
      );
    }
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState(widget.prefs)),
        ChangeNotifierProvider(create: (_) => AuthController()),
      ],
      child: const FadfadaApp(),
    );
  }
}

class FadfadaApp extends StatelessWidget {
  const FadfadaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fadfada',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      locale: app.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final scale = MediaQuery.of(context).textScaler;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: scale.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (auth.loading) return const SplashPage();
    if (!auth.loggedIn) return const WelcomePage();
    if (auth.profile == null) return const ProfileRetryPage();
    if (auth.isBanned) return const BannedPage();
    return const RootShell();
  }
}

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                gradient: AppColors.brandWide,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.violet.withOpacity(0.35),
                    blurRadius: 40,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: const Icon(Icons.forum_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 22),
            const Text(
              'فضفضة',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('tagline'),
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileRetryPage extends StatelessWidget {
  const ProfileRetryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return GradientScaffold(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: GlassCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.muted),
                const SizedBox(height: 12),
                Text(
                  context.tr('networkError'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: context.tr('retry'),
                  expand: false,
                  height: 44,
                  onPressed: () => auth.refresh(),
                ),
                const SizedBox(height: 10),
                GhostButton(
                  label: context.tr('logout'),
                  onPressed: () => auth.signOut(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BannedPage extends StatelessWidget {
  const BannedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return GradientScaffold(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.gpp_bad_rounded, size: 46, color: AppColors.danger),
                const SizedBox(height: 14),
                Text(
                  context.tr('youAreBanned'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                if ((auth.profile?.bannedReason ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    auth.profile!.bannedReason!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: context.tr('logout'),
                  onPressed: () => auth.signOut(),
                  expand: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
