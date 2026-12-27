import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'auth/auth_screen.dart';
import 'auth/intro.dart';
import 'core/ilustrasi.dart';
import 'core/reminders.dart';
import 'core/repo.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'pemilik/setup.dart';
import 'pemilik/shell.dart';
import 'penyewa/gabung.dart';
import 'penyewa/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('id_ID');
  await Pengingat.init();
  runApp(ChangeNotifierProvider(create: (_) => Session(), child: const KosKitaApp()));
}

class KosKitaApp extends StatelessWidget {
  const KosKitaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'KosKita',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const RootGate(),
  );
}

/// Menentukan halaman awal dari status akun:
/// belum masuk -> Masuk/Daftar; pemilik belum punya kos -> penyiapan kos;
/// penyewa belum gabung -> kode gabung; selain itu -> menu utama sesuai peran.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final Widget child;
    if (s.loading) {
      child = const SplashKosKita(key: ValueKey('loading'));
    } else if (s.user == null) {
      child = const PintuMasuk(key: ValueKey('auth'), masuk: AuthScreen());
    } else if (s.profile == null) {
      // Akun baru: data profil sedang dibuat. Tombol keluar untuk jaga-jaga kalau tidak kunjung muncul.
      child = Scaffold(
        key: const ValueKey('noprofile'),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              TextButton(onPressed: Repo.keluar, child: const Text('Keluar')),
            ],
          ),
        ),
      );
    } else if (s.profile!.isPemilik) {
      child = s.profile!.kosId == null
          ? const SetupDataKos(key: ValueKey('setup'))
          : PemilikShell(key: ValueKey('pemilik-${s.profile!.uid}'));
    } else {
      child = s.profile!.kamarId == null
          ? const GabungKode(key: ValueKey('gabung'))
          : PenyewaShell(key: ValueKey('penyewa-${s.profile!.uid}'));
    }
    return AnimatedSwitcher(duration: K.fadeDuration, child: child);
  }
}
