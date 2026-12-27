import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Gabung langkah 1: kode gabung enam karakter di enam kotak.
class GabungKode extends StatefulWidget {
  const GabungKode({super.key});
  @override
  State<GabungKode> createState() => _GabungKodeState();
}

class _GabungKodeState extends State<GabungKode> {
  final kode = TextEditingController();
  final fokus = FocusNode();
  bool busy = false;
  String? salah;

  @override
  void initState() {
    super.initState();
    kode.addListener(() => setState(() => salah = null));
    fokus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    kode.dispose();
    fokus.dispose();
    super.dispose();
  }

  Future<void> _gabung() async {
    setState(() => busy = true);
    try {
      final hasil = await Repo.cekKode(kode.text);
      if (!mounted) return;
      if (hasil == null) {
        setState(
          () => salah =
              'Kode ${kode.text} tidak ditemukan atau kamarnya sudah terisi. '
              'Cek lagi hurufnya, atau minta kode baru ke Ibu Kos.',
        );
      } else {
        await buka(context, IsiDataDiri(kamar: hasil.$1, kos: hasil.$2));
      }
    } catch (e) {
      if (mounted) setState(() => salah = 'Gagal memeriksa kode. Periksa koneksi internet.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Kode Gabung'),
      actions: [TextButton(onPressed: Repo.keluar, child: const Text('Keluar'))],
    ),
    body: KView(
      children: [
        const StepsBar(1, 3),
        const H2('Masukkan kode gabung'),
        const Muted('Kode terdiri dari 6 huruf atau angka, dibagikan oleh Ibu Kos.'),
        const SizedBox(height: 4),
        KSection(spacing: 12, children: [
          SizedBox(
            height: 60,
            child: Stack(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 6; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: _kotak(i))],
                  ],
                ),
                // Kolom isian tak terlihat di atas kotak: menerima ketikan dan tempel.
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: kode,
                      focusNode: fokus,
                      autofocus: true,
                      showCursor: false,
                      enableInteractiveSelection: false,
                      textCapitalization: TextCapitalization.characters,
                      keyboardType: TextInputType.visiblePassword,
                      maxLength: 6,
                      inputFormatters: [
                        TextInputFormatter.withFunction((o, n) {
                          final t = rapikanKode(n.text);
                          final c = t.length > 6 ? t.substring(0, 6) : t;
                          return TextEditingValue(
                            text: c,
                            selection: TextSelection.collapsed(offset: c.length),
                          );
                        }),
                      ],
                      decoration: const InputDecoration(counterText: '', border: InputBorder.none, filled: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(salah ?? 'Belum punya kode? Minta ke Ibu Kos.', style: TextStyle(fontSize: 13, color: salah != null ? K.bad : K.muted)),
          KButton.primary('Gabung', busy: busy, onPressed: kode.text.length == 6 ? _gabung : null),
        ]),
      ],
    ),
  );

  Widget _kotak(int i) {
    final t = kode.text;
    final isi = i < t.length ? t[i] : '';
    final aktif = fokus.hasFocus && (i == t.length || (t.length == 6 && i == 5));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: K.surface,
        borderRadius: BorderRadius.circular(K.rControl),
        border: Border.all(color: salah != null ? K.bad : (aktif ? K.secondary : K.inputLine), width: aktif ? 2 : 1),
      ),
      child: Text(isi, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
    );
  }
}

/// Gabung langkah 2: isi data diri.
class IsiDataDiri extends StatefulWidget {
  final Kamar kamar;
  final Kos kos;
  const IsiDataDiri({super.key, required this.kamar, required this.kos});
  @override
  State<IsiDataDiri> createState() => _IsiDataDiriState();
}

class _IsiDataDiriState extends State<IsiDataDiri> {
  final form = GlobalKey<FormState>();
  final nama = TextEditingController();
  late final wa = TextEditingController(text: tampilWa(context.read<Session>().profile?.wa ?? ''));
  final kampus = TextEditingController();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Isi Data Diri')),
    body: Form(
      key: form,
      child: KView(
        children: [
          const StepsBar(2, 3),
          const H2('Isi data diri'),
          const Muted('Ibu Kos melihat data ini di daftar penyewa.'),
          const SizedBox(height: 4),
          KSection(children: [
            KField(
              label: 'Nama lengkap',
              controller: nama,
              hint: 'Nama sesuai KTP',
              validator: (v) => (v ?? '').trim().length < 2 ? 'Isi nama lengkap' : null,
            ),
            KField(label: 'Nomor WhatsApp', controller: wa, readOnly: true, helper: 'Sesuai nomor saat mendaftar.'),
            KField(label: 'Kampus atau tempat kerja', controller: kampus, hint: 'Boleh dikosongkan'),
            KButton.primary(
              'Lanjut',
              onPressed: () {
                if (!form.currentState!.validate()) return;
                buka(context, InfoKamar(kamar: widget.kamar, kos: widget.kos, nama: nama.text.trim(), kampus: kampus.text.trim()));
              },
            ),
          ]),
        ],
      ),
    ),
  );
}

/// Gabung langkah 3: info kamar, lalu hubungkan akun dengan kamar.
class InfoKamar extends StatelessWidget {
  final Kamar kamar;
  final Kos kos;
  final String nama;
  final String kampus;
  const InfoKamar({super.key, required this.kamar, required this.kos, required this.nama, required this.kampus});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Info Kamar')),
    body: KView(
      children: [
        const StepsBar(3, 3),
        FotoPlaceholder('Foto kamar ${kamar.nomor} belum diunggah'),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kos.nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3)),
                  const SizedBox(height: 2),
                  Muted('Lantai ${kamar.lantai} · ${kos.alamat}'),
                ],
              ),
            ),
            const SizedBox(width: 12),
            KunciKamar(kamar.nomor, tinggi: 38),
          ],
        ),
        KCard.col([
          const Eyebrow('Biaya per bulan'),
          KvRows([
            KvRow('Sewa kamar', rp(kamar.sewa)),
            KvRow('Air', rp(kamar.air)),
            KvRow('Wifi ${kamar.wifiMbps} Mbps', rp(kamar.wifiHarga)),
            KvRow('Total per bulan', rp(kamar.totalBulanan), total: true),
          ]),
          Muted(
            'Jatuh tempo tiap tanggal ${kos.tanggalJatuhTempo}. Masa tenggang ${kos.masaTenggang} hari, '
            'setelahnya denda ${rp(kos.dendaPerHari)} per hari.',
          ),
        ]),
        if (kamar.fasilitas.isNotEmpty || kos.fasilitasBersama.isNotEmpty)
          KSection(
            title: 'Fasilitas',
            spacing: 4,
            children: [
              if (kamar.fasilitas.isNotEmpty) Text(kamar.fasilitas),
              if (kos.fasilitasBersama.isNotEmpty) Muted('Bersama: ${kos.fasilitasBersama}'),
            ],
          ),
        // Kontak pemilik hanya informasi di langkah ini; chat baru tersedia setelah bergabung.
        Row(
          children: [
            KAvatar(inisial(kos.namaPemilik)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kos.namaPemilik, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Muted('Bisa kamu chat dari menu Chat setelah bergabung.'),
                ],
              ),
            ),
          ],
        ),
        KButton.primary(
          'Masuk ke Beranda',
          onPressed: () async {
            final ok = await jalankan(
              context,
              () => Repo.gabung(kamar: kamar, kos: kos, nama: nama, kampus: kampus),
              pesan: 'Menghubungkan ke kamar…',
            );
            if (ok && context.mounted) keAwal(context);
          },
        ),
      ],
    ),
  );
}
