import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ilustrasi.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Intro aplikasi: tiga layar yang menjelaskan isi KosKita, tampil sekali sebelum Masuk.
class IntroScreen extends StatefulWidget {
  final VoidCallback onSelesai;
  const IntroScreen({super.key, required this.onSelesai});

  static const _kunci = 'introSelesai';
  static Future<bool> sudahDilihat() async =>
      (await SharedPreferences.getInstance()).getBool(_kunci) ?? false;
  static Future<void> tandai() async =>
      (await SharedPreferences.getInstance()).setBool(_kunci, true);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _page = PageController();
  int _i = 0;

  static const _isi = [
    (
      Gambar.introKos,
      'Kamarmu, Ibu Kosmu, satu aplikasi',
      'Gabung ke kos lewat kode dari Ibu Kos. Info kamar, tarif, dan fasilitas langsung tersimpan.',
    ),
    (
      Gambar.introBayar,
      'Bayar dan simpan buktinya',
      'Bayar digital, unggah bukti transfer, atau catat bayar tunai. Kuitansi lunas tersimpan rapi di Riwayat.',
    ),
    (
      Gambar.introIngat,
      'Tidak lupa jatuh tempo',
      'Pengingat muncul sebelum tanggal bayar. Butuh keringanan atau ada kendala? Chat Ibu Kos dari aplikasi.',
    ),
  ];

  Future<void> _selesai() async {
    await IntroScreen.tandai();
    widget.onSelesai();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final akhir = _i == _isi.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              // Tinggi tetap supaya judul tidak bergeser saat tombol Lewati hilang di layar terakhir.
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    const Text(
                      'KosKita',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: K.accent,
                      ),
                    ),
                    const Spacer(),
                    if (!akhir) KButton.quiet('Lewati', onPressed: _selesai),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _isi.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (context, i) {
                  final (g, judul, sub) = _isi[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Ilustrasi(g, height: 230),
                        const SizedBox(height: 32),
                        Text(
                          judul,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          sub,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: K.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _isi.length; i++)
                        AnimatedContainer(
                          duration: K.fadeDuration,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _i ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _i ? K.accent : K.stepOff,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  KButton.primary(
                    akhir ? 'Mulai pakai KosKita' : 'Lanjut',
                    onPressed: akhir
                        ? _selesai
                        : () => _page.nextPage(
                            duration: K.navDuration,
                            curve: K.navCurve,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pintu masuk untuk pengguna yang belum masuk: intro sekali, lalu layar Masuk/Daftar.
class PintuMasuk extends StatefulWidget {
  final Widget masuk;
  const PintuMasuk({super.key, required this.masuk});
  @override
  State<PintuMasuk> createState() => _PintuMasukState();
}

class _PintuMasukState extends State<PintuMasuk> {
  bool? _sudah;

  @override
  void initState() {
    super.initState();
    IntroScreen.sudahDilihat().then((v) {
      if (mounted) setState(() => _sudah = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = switch (_sudah) {
      null => const SizedBox.shrink(key: ValueKey('cek')),
      false => IntroScreen(
        key: const ValueKey('intro'),
        onSelesai: () => setState(() => _sudah = true),
      ),
      true => KeyedSubtree(key: const ValueKey('masuk'), child: widget.masuk),
    };
    return AnimatedSwitcher(duration: K.fadeDuration, child: child);
  }
}
