import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

final _angka = [FilteringTextInputFormatter.digitsOnly];
int _n(TextEditingController c, [int d = 0]) => int.tryParse(c.text.replaceAll('.', '')) ?? d;

/// Penyiapan kos langkah 1: data kos, aturan tagihan, dan rekening tujuan transfer.
class SetupDataKos extends StatefulWidget {
  const SetupDataKos({super.key});
  @override
  State<SetupDataKos> createState() => _SetupDataKosState();
}

class _SetupDataKosState extends State<SetupDataKos> {
  final form = GlobalKey<FormState>();
  final pemilik = TextEditingController();
  final nama = TextEditingController();
  final alamat = TextEditingController();
  final tempo = TextEditingController(text: '10');
  final tenggang = TextEditingController(text: '3');
  final denda = TextEditingController(text: '10000');
  final bank = TextEditingController();
  final rek = TextEditingController();
  final atasNama = TextEditingController();
  final fasilitas = TextEditingController(text: 'Dapur bersama, Parkir motor, Jemuran');

  String? _wajib(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  void _lanjut() {
    if (!form.currentState!.validate()) return;
    buka(
      context,
      SetupDataKamar(
        namaPemilik: pemilik.text.trim(),
        dataKos: {
          'nama': nama.text.trim(),
          'alamat': alamat.text.trim(),
          'tanggalJatuhTempo': _n(tempo, 10).clamp(1, 28),
          'masaTenggang': _n(tenggang, 3),
          'dendaPerHari': _n(denda, 10000),
          'bank': bank.text.trim(),
          'noRekening': rek.text.trim(),
          'atasNama': atasNama.text.trim(),
          'fasilitasBersama': fasilitas.text.trim(),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Data Kos'),
      actions: [TextButton(onPressed: Repo.keluar, child: const Text('Keluar'))],
    ),
    body: Form(
      key: form,
      child: KView(
        children: [
          const StepsBar(1, 3),
          const H2('Ceritakan tentang kosmu'),
          const Muted('Data ini tampil di aplikasi penyewa.'),
          const SizedBox(height: 4),
          KSection(children: [
            KField(label: 'Nama pemilik', controller: pemilik, hint: 'Nama yang dikenal penyewa', validator: _wajib),
            KField(label: 'Nama kos', controller: nama, hint: 'Nama di papan kos', validator: _wajib),
            KField(label: 'Alamat', controller: alamat, hint: 'Jalan, nomor, dan kelurahan', validator: _wajib),
            KField(label: 'Fasilitas bersama', controller: fasilitas, hint: 'Pisahkan dengan koma'),
          ]),
          const _Pemisah(),
          KSection(title: 'Aturan tagihan', children: [
            KField(
              label: 'Tagihan jatuh tempo tiap tanggal',
              controller: tempo,
              keyboard: TextInputType.number,
              formatters: _angka,
              helper: 'Tanggal 1 sampai 28.',
              validator: (v) {
                final n = int.tryParse(v ?? '');
                return n == null || n < 1 || n > 28 ? 'Isi tanggal 1 sampai 28' : null;
              },
            ),
            KField(
              label: 'Masa tenggang (hari)',
              controller: tenggang,
              keyboard: TextInputType.number,
              formatters: _angka,
              validator: _wajib,
            ),
            KField(
              label: 'Denda per hari setelah masa tenggang (Rp)',
              controller: denda,
              keyboard: TextInputType.number,
              formatters: _angka,
              validator: _wajib,
            ),
          ]),
          const _Pemisah(),
          KSection(title: 'Rekening tujuan transfer', sub: 'Ditampilkan ke penyewa di halaman unggah bukti transfer.', children: [
            KField(label: 'Nama bank', controller: bank, hint: 'Nama bank atau e-wallet', validator: _wajib),
            KField(label: 'No. rekening', controller: rek, keyboard: TextInputType.number, validator: _wajib),
            KField(label: 'Atas nama', controller: atasNama, validator: _wajib),
          ]),
          KButton.primary('Lanjut', onPressed: _lanjut),
        ],
      ),
    ),
  );
}

class _Kelompok {
  final dari = TextEditingController(text: '01');
  final sampai = TextEditingController(text: '06');
  final lantai = TextEditingController(text: '1');
  final sewa = TextEditingController(text: '800000');
  final air = TextEditingController(text: '40000');
  int wifi = 10;
  final fasilitas = TextEditingController(text: 'Kasur, Lemari');

  List<String> get nomor => nomorKamarRentang(_n(dari), _n(sampai));
}

/// Penyiapan kos langkah 2: kamar dan tarif. Kamar dengan harga sama diatur sekaligus.
class SetupDataKamar extends StatefulWidget {
  final String namaPemilik;
  final Map<String, dynamic> dataKos;
  const SetupDataKamar({super.key, required this.namaPemilik, required this.dataKos});
  @override
  State<SetupDataKamar> createState() => _SetupDataKamarState();
}

class _SetupDataKamarState extends State<SetupDataKamar> {
  final kelompok = [_Kelompok()];
  String pesan = '';

  int get totalKamar => kelompok.fold(0, (a, k) => a + k.nomor.length);

  Future<void> _simpan() async {
    final semua = <String>{};
    for (final k in kelompok) {
      if (k.nomor.isEmpty) {
        setState(() => pesan = 'Nomor kamar "sampai" harus lebih besar atau sama dengan "dari".');
        return;
      }
      for (final n in k.nomor) {
        if (!semua.add(n)) {
          setState(() => pesan = 'Kamar $n tercantum di lebih dari satu kelompok.');
          return;
        }
      }
    }
    final daftar = <Map<String, dynamic>>[
      for (final k in kelompok)
        for (final n in k.nomor)
          {
            'nomor': n,
            'lantai': _n(k.lantai, 1),
            'sewa': _n(k.sewa),
            'air': _n(k.air),
            'wifiMbps': k.wifi,
            'wifiHarga': paketWifiBawaan.firstWhere((p) => p.mbps == k.wifi).harga,
            'fasilitas': k.fasilitas.text.trim(),
          },
    ];
    List<Kamar> hasil = [];
    final ok = await jalankan(context, () async {
      hasil = await Repo.buatKos(namaPemilik: widget.namaPemilik, dataKos: widget.dataKos, kamarList: daftar);
    }, pesan: 'Membuat ${daftar.length} kamar…');
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SetupKodeGabung(kamar: hasil, namaKos: widget.dataKos['nama'] as String),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Data Kamar')),
    body: KView(
      children: [
        const StepsBar(2, 3),
        const H2('Atur harga per kamar'),
        const Muted('Kamar dengan harga sama bisa diatur sekaligus.'),
        for (var i = 0; i < kelompok.length; i++) _kartuKelompok(i),
        KButton.secondary(
          '+ Tambah kelompok kamar',
          onPressed: () => setState(() {
            final k = _Kelompok();
            final last = kelompok.last.nomor;
            final mulai = last.isEmpty ? 1 : int.parse(last.last) + 1;
            k.dari.text = mulai.toString().padLeft(2, '0');
            k.sampai.text = (mulai + 4).toString().padLeft(2, '0');
            kelompok.add(k);
          }),
        ),
        if (pesan.isNotEmpty) Text(pesan, style: const TextStyle(color: K.bad, fontSize: 13)),
        KButton.primary('Lanjut, buat $totalKamar kamar', onPressed: totalKamar > 0 ? _simpan : null),
      ],
    ),
  );

  Widget _kartuKelompok(int i) {
    final k = kelompok[i];
    Widget dua(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 10),
        Expanded(child: b),
      ],
    );
    return KCard.col([
      Row(
        children: [
          Expanded(child: H3('Kelompok ${i + 1} · ${k.nomor.length} kamar')),
          if (kelompok.length > 1)
            IconButton(
              tooltip: 'Hapus kelompok',
              icon: const Icon(Icons.delete_outline, color: K.bad),
              onPressed: () => setState(() => kelompok.removeAt(i)),
            ),
        ],
      ),
      dua(
        KField(
          label: 'Kamar dari',
          controller: k.dari,
          keyboard: TextInputType.number,
          formatters: _angka,
          onChanged: (_) => setState(() {}),
        ),
        KField(
          label: 'Sampai',
          controller: k.sampai,
          keyboard: TextInputType.number,
          formatters: _angka,
          onChanged: (_) => setState(() {}),
        ),
      ),
      dua(
        KField(label: 'Lantai', controller: k.lantai, keyboard: TextInputType.number, formatters: _angka),
        KField(label: 'Sewa per bulan', controller: k.sewa, keyboard: TextInputType.number, formatters: _angka),
      ),
      dua(
        KField(label: 'Air per bulan', controller: k.air, keyboard: TextInputType.number, formatters: _angka),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Paket wifi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            // Kolomnya setengah lebar: pilihan cukup "30 Mbps", harganya ditulis di bawah.
            DropdownButtonFormField<int>(
              initialValue: k.wifi,
              isExpanded: true,
              style: const TextStyle(fontFamily: K.font, fontSize: 15, color: K.ink),
              items: [
                for (final p in paketWifiBawaan)
                  DropdownMenuItem(value: p.mbps, child: Text('${p.mbps} Mbps', maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => k.wifi = v ?? 10),
            ),
            const SizedBox(height: 6),
            Text(
              '${rp(paketWifiBawaan.firstWhere((p) => p.mbps == k.wifi).harga)} per bulan',
              style: const TextStyle(fontSize: 12, color: K.muted),
            ),
          ],
        ),
      ),
      KField(label: 'Fasilitas kamar', controller: k.fasilitas),
    ]);
  }
}

/// Penyiapan kos langkah 3: bagikan kode gabung ke penyewa.
class SetupKodeGabung extends StatelessWidget {
  final List<Kamar> kamar;
  final String namaKos;
  const SetupKodeGabung({super.key, required this.kamar, required this.namaKos});

  String get _teks =>
      'Kode gabung $namaKos di aplikasi KosKita:\n'
      '${kamar.map((k) => 'Kamar ${k.nomor}: ${k.kode}').join('\n')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat Kode Gabung'), automaticallyImplyLeading: false),
    body: KView(
      children: [
        const StepsBar(3, 3),
        const H2('Bagikan kode ke penyewa'),
        const Muted('Satu kode untuk satu kamar. Penyewa memasukkannya saat pertama membuka KosKita.'),
        KCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < kamar.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: i < kamar.length - 1 ? const BoxDecoration(border: Border(bottom: BorderSide(color: K.line))) : null,
                  child: Row(
                    children: [
                      KunciKamar(kamar[i].nomor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kamar[i].kode,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Eyebrow('Lantai ${kamar[i].lantai}'),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin kode kamar ${kamar[i].nomor}',
                        icon: const Icon(Icons.copy_rounded, color: K.secondary),
                        onPressed: () => salin(context, kamar[i].kode),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const Muted('Kode juga bisa dilihat kapan saja di menu Kamar.'),
        BtnRow([
          KButton.secondary(
            'Bagikan semua lewat WhatsApp',
            icon: Icons.chat_outlined,
            onPressed: () async {
              final ok = await launchUrl(
                Uri.parse('https://wa.me/?text=${Uri.encodeComponent(_teks)}'),
                mode: LaunchMode.externalApplication,
              );
              if (!ok) await SharePlus.instance.share(ShareParams(text: _teks));
            },
          ),
          KButton.primary('Selesai, ke Beranda', onPressed: () => keAwal(context)),
        ]),
      ],
    ),
  );
}

/// Garis tipis pemisah antarbagian formulir panjang.
class _Pemisah extends StatelessWidget {
  const _Pemisah();
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider());
}
