import 'package:flutter/material.dart';

import '../core/ilustrasi.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Layar Masuk dan Daftar (Layar 1 dokumen rancangan): tab Masuk/Daftar,
/// kartu pilihan peran, nomor WhatsApp, kata sandi dengan tombol tampilkan.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool daftar = false;
  Peran? peran;
  final wa = TextEditingController();
  final sandi = TextEditingController();
  bool busy = false;
  String pesan = '';

  @override
  void initState() {
    super.initState();
    wa.addListener(() => setState(() {}));
    sandi.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    wa.dispose();
    sandi.dispose();
    super.dispose();
  }

  bool get _sandiKuat => sandi.text.length >= 8 && RegExp(r'[A-Za-z]').hasMatch(sandi.text) && RegExp(r'[0-9]').hasMatch(sandi.text);
  bool get _siap => waValid(wa.text) && (daftar ? (_sandiKuat && peran != null) : sandi.text.isNotEmpty);

  Future<void> _kirim() async {
    setState(() {
      busy = true;
      pesan = '';
    });
    try {
      if (daftar) {
        await Repo.daftar(wa: wa.text, sandi: sandi.text, peran: peran!);
      } else {
        await Repo.masuk(wa: wa.text, sandi: sandi.text);
      }
      // RootGate otomatis membuka penyiapan kos (pemilik) atau gabung kos (penyewa).
    } catch (e) {
      if (mounted) setState(() => pesan = Repo.pesanAuth(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: KView(
        children: [
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KosKita',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: K.accent, letterSpacing: -.2),
              ),
              const SizedBox(height: 18),
              Text(
                daftar ? 'Buat akun KosKita' : 'Masuk untuk lihat tagihan kosmu',
                style: const TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -.4),
              ),
              const SizedBox(height: 8),
              const Muted('Tagihan, bukti bayar, dan pengajuan tersimpan di satu tempat.'),
              const SizedBox(height: 8),
            ],
          ),
          KSeg<bool>(
            options: const [(false, 'Masuk'), (true, 'Daftar')],
            value: daftar,
            onChanged: (v) => setState(() {
              daftar = v;
              pesan = '';
            }),
          ),
          if (daftar) ...[
            const H3('Daftar sebagai'),
            Row(
              children: [
                Expanded(
                  child: _KartuPeran(
                    gambar: Gambar.peranPemilik,
                    judul: 'Pemilik kos',
                    sub: 'Atur kamar dan tagihan, cek pembayaran.',
                    aktif: peran == Peran.pemilik,
                    onTap: () => setState(() => peran = Peran.pemilik),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KartuPeran(
                    gambar: Gambar.peranPenyewa,
                    judul: 'Penyewa',
                    sub: 'Bayar tagihan dan simpan bukti.',
                    aktif: peran == Peran.penyewa,
                    onTap: () => setState(() => peran = Peran.penyewa),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 2),
          KSection(children: [
            KField(label: 'Nomor WhatsApp', controller: wa, hint: 'Nomor yang aktif di WhatsApp', keyboard: TextInputType.phone),
            KField(
              label: 'Kata sandi',
              controller: sandi,
              password: true,
              helper: daftar ? 'Minimal 8 karakter, ada huruf dan angka.' : null,
            ),
            if (pesan.isNotEmpty) Text(pesan, style: const TextStyle(color: K.bad, fontSize: 13)),
            KButton.primary(daftar ? 'Daftar' : 'Masuk', busy: busy, onPressed: _siap ? _kirim : null),
            if (daftar && peran == null) const Muted('Pilih peran dulu: pemilik kos atau penyewa.'),
            const Muted('Dengan melanjutkan, kamu menyetujui Syarat dan Kebijakan Privasi KosKita.'),
          ]),
        ],
      ),
    ),
  );
}

class _KartuPeran extends StatelessWidget {
  final Gambar gambar;
  final String judul;
  final String sub;
  final bool aktif;
  final VoidCallback onTap;
  const _KartuPeran({required this.gambar, required this.judul, required this.sub, required this.aktif, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: aktif ? K.accentSoft : K.surface,
        borderRadius: BorderRadius.circular(K.rCard),
        border: Border.all(color: aktif ? K.accent : K.line, width: aktif ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Ilustrasi(gambar, height: 58),
              const Spacer(),
              Icon(aktif ? Icons.check_circle : Icons.circle_outlined, size: 20, color: aktif ? K.accent : K.stepOff),
            ],
          ),
          const SizedBox(height: 10),
          Text(judul, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12, color: K.muted)),
        ],
      ),
    ),
  );
}
