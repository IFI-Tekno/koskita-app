import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/grafik.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';

/// Rekap keuangan pemilik: uang sewa masuk per bulan (12 bulan) dan rincian per kamar untuk satu bulan.
/// Semua angka dihitung dari tagihan di Firestore, tidak ada angka contoh.
class LaporanKeuangan extends StatelessWidget {
  final PemilikData d;
  const LaporanKeuangan(this.d, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Rekap Keuangan')),
    body: Watch<List<Tagihan>>(
      Repo.tagihanPemilik(d.u.uid),
      id: 'laporan/${d.u.uid}',
      builder: (context, tagihan) => LaporanKonten(tagihan: tagihan, bulanIni: kunciBulan(DateTime.now())),
    ),
  );
}

class LaporanKonten extends StatefulWidget {
  final List<Tagihan> tagihan;
  final String bulanIni;
  const LaporanKonten({super.key, required this.tagihan, required this.bulanIni});
  @override
  State<LaporanKonten> createState() => _LaporanKontenState();
}

class _LaporanKontenState extends State<LaporanKonten> {
  late String pilih = widget.bulanIni;

  @override
  Widget build(BuildContext context) {
    final tagihan = widget.tagihan;
    final bulan12 = bulanTerakhir(widget.bulanIni, 12).reversed.toList();
    final perBulan = {for (final b in bulan12) b: tagihan.where((t) => t.bulan == b).toList()};
    final adaData = perBulan.values.any((l) => l.isNotEmpty);
    if (!adaData) {
      return const KView(
        children: [
          EmptyState(
            icon: Icons.table_chart_outlined,
            title: 'Belum ada tagihan untuk direkap',
            sub: 'Rekap muncul setelah tagihan pertama terbit untuk kamar yang terisi.',
          ),
        ],
      );
    }

    final masuk = pemasukanPerBulan(tagihan);
    final total12 = bulan12.fold<int>(0, (a, b) => a + (masuk[b] ?? 0));
    final denda12 = bulan12.fold<int>(0, (a, b) => a + perBulan[b]!.where((t) => t.lunas).fold<int>(0, (x, t) => x + t.dendaDibayar));
    final bulanAda = bulan12.where((b) => perBulan[b]!.isNotEmpty).toList();
    final rata = bulanAda.isEmpty ? 0 : total12 ~/ bulanAda.length;

    final rinci = perBulan[pilih] ?? tagihan.where((t) => t.bulan == pilih).toList();
    rinci.sort((a, b) => a.kamarNomor.compareTo(b.kamarNomor));

    return KView(
      children: [
        const Muted('Uang sewa yang sudah lunas, dihitung dari tagihan setiap bulan.'),
        Row(
          children: [
            Expanded(child: _Ringkas('Masuk 12 bulan', rp(total12))),
            const SizedBox(width: 8),
            Expanded(child: _Ringkas('Rata-rata per bulan', rp(rata))),
          ],
        ),
        if (denda12 > 0) Muted('Termasuk denda keterlambatan ${rp(denda12)}.'),
        const SizedBox(height: 4),
        KSection(
          title: 'Per bulan',
          sub: 'Ketuk satu bulan untuk melihat rincian per kamar.',
          spacing: 0,
          children: [
            _TabelBulan(
              bulan: [for (final b in bulanAda) (b, perBulan[b]!, masuk[b] ?? 0)],
              pilih: pilih,
              onPilih: (b) => setState(() => pilih = b),
            ),
          ],
        ),
        const SizedBox(height: 4),
        KSection(
          title: 'Rincian ${namaBulan(pilih)}',
          spacing: 0,
          children: [
            if (rinci.isEmpty)
              const Muted('Tidak ada tagihan di bulan ini.')
            else
              KTabel(
                kolom: const ['Kamar', 'Penyewa', 'Tagihan', 'Status'],
                flex: const {0: 2, 1: 4, 2: 4, 3: 4},
                angka: const {2},
                baris: [
                  for (final t in rinci)
                    [
                      t.kamarNomor,
                      t.tenantNama,
                      rp(t.lunas ? t.total + t.dendaDibayar : t.totalDenganDenda()),
                      _status(t),
                    ],
                ],
                total: [
                  '',
                  '${rinci.where((t) => t.lunas).length} dari ${rinci.length} lunas',
                  rp(rinci.where((t) => t.lunas).fold<int>(0, (a, t) => a + t.total + t.dendaDibayar)),
                  'masuk',
                ],
              ),
          ],
        ),
      ],
    );
  }

  String _status(Tagihan t) => switch (t.status) {
    StatusTagihan.lunas => 'Lunas',
    StatusTagihan.menunggu => 'Menunggu',
    StatusTagihan.ditolak => 'Ditolak',
    StatusTagihan.terbit => t.menunggak() ? 'Terlambat' : 'Belum bayar',
  };
}

class _Ringkas extends StatelessWidget {
  final String label;
  final String nilai;
  const _Ringkas(this.label, this.nilai);
  @override
  Widget build(BuildContext context) => KCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: 4),
        Text(
          nilai,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.3, fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ],
    ),
  );
}

/// Tabel per bulan yang barisnya bisa dipilih. Baris terpilih ditandai latar hijau muda dan titik.
class _TabelBulan extends StatelessWidget {
  final List<(String, List<Tagihan>, int)> bulan;
  final String pilih;
  final ValueChanged<String> onPilih;
  const _TabelBulan({required this.bulan, required this.pilih, required this.onPilih});

  @override
  Widget build(BuildContext context) {
    const kepala = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: K.muted);
    const isi = TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]);
    Widget sel(String t, int flex, TextStyle g, {bool kanan = false}) => Expanded(
      flex: flex,
      child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: kanan ? TextAlign.right : TextAlign.left, style: g),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: K.surface, borderRadius: BorderRadius.circular(K.rCard), border: Border.all(color: K.line)),
      child: Column(
        children: [
          Container(
            color: const Color(0xFFF3F2EC),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                sel('Bulan', 4, kepala),
                sel('Lunas', 3, kepala, kanan: true),
                sel('Masuk', 5, kepala, kanan: true),
              ],
            ),
          ),
          for (var i = 0; i < bulan.length; i++)
            Material(
              color: bulan[i].$1 == pilih ? K.accentSoft : Colors.transparent,
              child: InkWell(
                onTap: () => onPilih(bulan[i].$1),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: K.line))),
                  child: Row(
                    children: [
                      sel(namaBulanPendek(bulan[i].$1), 4, isi.copyWith(fontWeight: bulan[i].$1 == pilih ? FontWeight.w700 : FontWeight.w400)),
                      sel('${bulan[i].$2.where((t) => t.lunas).length}/${bulan[i].$2.length}', 3, isi, kanan: true),
                      sel(rp(bulan[i].$3), 5, isi.copyWith(fontWeight: FontWeight.w600), kanan: true),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
