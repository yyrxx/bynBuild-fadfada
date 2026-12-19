import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth.dart';
import 'core.dart';
import 'shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  langN.value = prefs.getString('lang');
  themeN.value = switch (prefs.getString('theme')) {
    'light' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  };
  if (kUrl.isNotEmpty && kKey.isNotEmpty) {
    await Supabase.initialize(url: kUrl, anonKey: kKey);
  }
  runApp(const App());
}

ThemeData _theme(bool dark) {
  final cs = ColorScheme.fromSeed(
    seedColor: const Color(0xFF8B5CF6),
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: dark ? const Color(0xFFB49BFF) : const Color(0xFF7655E8),
    onPrimary: dark ? const Color(0xFF1B1048) : Colors.white,
    secondary: const Color(0xFF46B8F5),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: dark ? const Color(0xFF0B1030) : const Color(0xFFF4F3FF),
  );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([langN, themeN]),
      builder: (_, __) {
        final lang = langN.value;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FADFADA',
          locale: Locale(lang ?? 'ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: themeN.value,
          theme: _theme(false),
          darkTheme: _theme(true),
          home: (kUrl.isEmpty || kKey.isEmpty)
              ? const SetupPage()
              : lang == null
                  ? const LangPage()
                  : const Gate(),
        );
      },
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: db.auth.onAuthStateChange,
        builder: (_, __) => db.auth.currentSession == null ? const AuthPage() : const Shell(),
      );
}
