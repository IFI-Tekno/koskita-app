import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'theme.dart';

/// Nama ilustrasi di assets/ilustrasi. Semua digambar khusus untuk KosKita dengan palet DESIGN.md.
enum Gambar {
  introKos('intro_kos'),
  introBayar('intro_bayar'),
  introIngat('intro_ingat'),
  peranPenyewa('peran_penyewa'),
  peranPemilik('peran_pemilik'),
  metodeDigital('metode_digital'),
  metodeTransfer('metode_transfer'),
  metodeTunai('metode_tunai'),
  sukses('sukses'),
  terkirim('terkirim'),
  kosong('kosong');

  final String file;
  const Gambar(this.file);
}

class Ilustrasi extends StatelessWidget {
  final Gambar gambar;
  final double height;
  final String? label;
  const Ilustrasi(this.gambar, {super.key, this.height = 160, this.label});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/ilustrasi/${gambar.file}.svg',
    height: height,
    fit: BoxFit.contain,
    // Ilustrasi hanya hiasan pendukung teks di sebelahnya, kecuali diberi label.
    excludeFromSemantics: label == null,
    semanticsLabel: label,
    placeholderBuilder: (_) => SizedBox(height: height),
  );
}

/// Layar pembuka saat aplikasi memuat sesi: hijau KosKita dengan label kunci kamar.
class SplashKosKita extends StatelessWidget {
  const SplashKosKita({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: K.accent,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'KosKita',
            style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -.6),
          ),
          SizedBox(height: 6),
          Text('Urusan kos, beres bareng.', style: TextStyle(color: Color(0xFFCFE0D3), fontSize: 14)),
          SizedBox(height: 32),
          SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
        ],
      ),
    ),
  );
}
