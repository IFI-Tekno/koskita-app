import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'format.dart';
import 'models.dart';
import 'theme.dart';

/// Diagram dan tabel KosKita. Setiap diagram menjawab satu pertanyaan, dan judulnya menulis pertanyaan itu.
/// Warna selalu disertai label teks, tidak pernah warna saja (DESIGN.md).

// ---------- Perhitungan (dipisah supaya bisa diuji) ----------

/// Kunci bulan `n` bulan terakhir sampai [bulan], urut dari yang paling lama.
List<String> bulanTerakhir(String bulan, int n) {
  final p = bulan.split('-');
  final akhir = DateTime(int.parse(p[0]), int.parse(p[1]));
  return [
    for (var i = n - 1; i >= 0; i--)
      () {
        final d = DateTime(akhir.year, akhir.month - i);
        return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
      }(),
  ];
}

/// Uang yang benar-benar masuk per bulan tagihan: tagihan lunas (termasuk denda yang dibayar).
Map<String, int> pemasukanPerBulan(Iterable<Tagihan> tagihan) {
  final m = <String, int>{};
  for (final t in tagihan.where((t) => t.lunas)) {
    m[t.bulan] = (m[t.bulan] ?? 0) + t.total + t.dendaDibayar;
  }
  return m;
}

enum Ketepatan { tepat, tenggang, terlambat, belum }

/// Tepat waktu: lunas sebelum/pada jatuh tempo. Tenggang: lunas dalam masa tenggang.
/// Terlambat: lunas setelah masa tenggang, atau belum lunas padahal masa tenggang sudah lewat.
Ketepatan ketepatan(Tagihan t, [DateTime? now]) {
  final tempo = DateTime(t.jatuhTempo.year, t.jatuhTempo.month, t.jatuhTempo.day, 23, 59, 59);
  final batas = tempo.add(Duration(days: t.masaTenggang));
  if (t.lunas) {
    final kapan = t.dibayarPada ?? tempo;
    if (!kapan.isAfter(tempo)) return Ketepatan.tepat;
    if (!kapan.isAfter(batas)) return Ketepatan.tenggang;
    return Ketepatan.terlambat;
  }
  return (now ?? DateTime.now()).isAfter(batas) ? Ketepatan.terlambat : Ketepatan.belum;
}

/// Rupiah singkat untuk label diagram: 940rb, 2,8jt.
String rpSingkat(int v) {
  if (v >= 1000000) {
    final jt = v / 1000000;
    final s = jt >= 10 ? jt.toStringAsFixed(0) : jt.toStringAsFixed(1);
    return '${s.replaceAll('.', ',').replaceAll(',0', '')}jt';
  }
  if (v >= 1000) return '${(v / 1000).round()}rb';
  return '$v';
}

// ---------- Warna diagram ----------

class WarnaGrafik {
  static const lunas = K.accent;
  static const menunggu = Color(0xFFD9A441);
  static const terlambat = Color(0xFFC8553D);
  static const belum = Color(0xFFDEDBCE);
  static const tenggang = Color(0xFF8DB59C);
}

// ---------- Donut ----------

class Segmen {
  final String label;
  final int nilai;
  final Color warna;
  const Segmen(this.label, this.nilai, this.warna);
}

/// Donut dengan angka di tengah dan legenda berlabel di sampingnya.
class DonutStatus extends StatelessWidget {
  final List<Segmen> segmen;
  final String tengah;
  final String bawahTengah;
  final double ukuran;
  const DonutStatus({super.key, required this.segmen, required this.tengah, required this.bawahTengah, this.ukuran = 128});

  @override
  Widget build(BuildContext context) {
    final total = segmen.fold<int>(0, (a, s) => a + s.nilai);
    return Semantics(
      label: '$tengah $bawahTengah. ${segmen.map((s) => '${s.label} ${s.nilai}').join(', ')}',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: ukuran,
            height: ukuran,
            child: CustomPaint(
              painter: _Donut(segmen, total),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tengah,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5, fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                    Text(bawahTengah, style: const TextStyle(fontSize: 11, color: K.muted, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in segmen)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: s.warna, borderRadius: BorderRadius.circular(3))),
                        const SizedBox(width: 8),
                        Expanded(child: Text(s.label, style: const TextStyle(fontSize: 13))),
                        Text(
                          '${s.nilai}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Donut extends CustomPainter {
  final List<Segmen> segmen;
  final int total;
  _Donut(this.segmen, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    const tebal = 16.0;
    final rect = Offset.zero & size;
    final busur = rect.deflate(tebal / 2);
    final kuas = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal;
    if (total == 0) {
      canvas.drawArc(busur, 0, math.pi * 2, false, kuas..color = WarnaGrafik.belum);
      return;
    }
    // Celah tipis antarsegmen supaya batas terbaca tanpa garis tambahan.
    const celah = 0.035;
    var mulai = -math.pi / 2;
    final aktif = segmen.where((s) => s.nilai > 0).length;
    for (final s in segmen) {
      if (s.nilai == 0) continue;
      final sapu = s.nilai / total * math.pi * 2;
      canvas.drawArc(busur, mulai + (aktif > 1 ? celah / 2 : 0), sapu - (aktif > 1 ? celah : 0), false, kuas..color = s.warna);
      mulai += sapu;
    }
  }

  @override
  bool shouldRepaint(covariant _Donut old) => old.total != total || old.segmen != segmen;
}

// ---------- Grafik batang ----------

/// Batang per bulan. Bulan yang disorot (biasanya bulan berjalan) memakai warna aksen dan menampilkan nilainya.
class GrafikBatang extends StatelessWidget {
  final List<(String, int)> data;
  final int? sorot;
  final double tinggi;
  const GrafikBatang({super.key, required this.data, this.sorot, this.tinggi = 150});

  @override
  Widget build(BuildContext context) {
    final maks = data.fold<int>(0, (a, d) => math.max(a, d.$2));
    return Semantics(
      label: data.map((d) => '${d.$1} ${rp(d.$2)}').join(', '),
      excludeSemantics: true,
      child: SizedBox(
        height: tinggi,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < data.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        data[i].$2 == 0 ? '–' : rpSingkat(data[i].$2),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == sorot ? FontWeight.w800 : FontWeight.w600,
                          color: i == sorot ? K.ink : K.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: maks == 0 ? 0 : data[i].$2 / maks),
                        duration: const Duration(milliseconds: 420),
                        curve: K.navCurve,
                        builder: (context, v, _) => Container(
                          height: math.max(4, (tinggi - 44) * v),
                          decoration: BoxDecoration(
                            color: i == sorot ? WarnaGrafik.lunas : const Color(0xFFB9D3C2),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(2)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        data[i].$1,
                        maxLines: 1,
                        style: TextStyle(fontSize: 11, color: i == sorot ? K.ink : K.muted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------- Strip ketepatan bayar ----------

class StripKetepatan extends StatelessWidget {
  final List<(String, Ketepatan?)> bulan;
  const StripKetepatan({super.key, required this.bulan});

  static (Color, String) gaya(Ketepatan? k) => switch (k) {
    Ketepatan.tepat => (WarnaGrafik.lunas, 'Tepat waktu'),
    Ketepatan.tenggang => (WarnaGrafik.tenggang, 'Masa tenggang'),
    Ketepatan.terlambat => (WarnaGrafik.terlambat, 'Terlambat'),
    Ketepatan.belum => (WarnaGrafik.menunggu, 'Belum lunas'),
    null => (const Color(0xFFF0EEE6), 'Tidak ada tagihan'),
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          for (var i = 0; i < bulan.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Tooltip(
                message: '${bulan[i].$1}: ${gaya(bulan[i].$2).$2}',
                child: Column(
                  children: [
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: gaya(bulan[i].$2).$1,
                        borderRadius: BorderRadius.circular(6),
                        border: bulan[i].$2 == null ? Border.all(color: K.line) : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(bulan[i].$1, style: const TextStyle(fontSize: 10, color: K.muted, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          for (final k in [Ketepatan.tepat, Ketepatan.tenggang, Ketepatan.terlambat, Ketepatan.belum])
            if (bulan.any((b) => b.$2 == k))
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: gaya(k).$1, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 6),
                  Text(gaya(k).$2, style: const TextStyle(fontSize: 12, color: K.muted)),
                ],
              ),
        ],
      ),
    ],
  );
}

// ---------- Tabel ----------

/// Tabel ringkas: kolom angka rata kanan dengan angka tabular; baris total tebal dengan garis atas.
class KTabel extends StatelessWidget {
  final List<String> kolom;
  final List<List<String>> baris;
  final List<String>? total;
  final Set<int> angka;
  final Map<int, int> flex;
  const KTabel({super.key, required this.kolom, required this.baris, this.total, this.angka = const {}, this.flex = const {}});

  Widget _sel(int i, String teks, TextStyle gaya) => Expanded(
    flex: flex[i] ?? 2,
    child: Text(
      teks,
      textAlign: angka.contains(i) ? TextAlign.right : TextAlign.left,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gaya.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );

  Widget _baris(List<String> isi, TextStyle gaya, {bool garis = true, Color? latar}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: latar,
      border: garis ? const Border(bottom: BorderSide(color: K.line)) : null,
    ),
    child: Row(children: [for (var i = 0; i < isi.length; i++) ...[if (i > 0) const SizedBox(width: 8), _sel(i, isi[i], gaya)]]),
  );

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: K.surface,
      borderRadius: BorderRadius.circular(K.rCard),
      border: Border.all(color: K.line),
    ),
    child: Column(
      children: [
        _baris(kolom, const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: K.muted), latar: const Color(0xFFF3F2EC)),
        for (var r = 0; r < baris.length; r++)
          _baris(baris[r], const TextStyle(fontSize: 13, color: K.ink), garis: r < baris.length - 1 || total != null),
        if (total != null) _baris(total!, const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: K.ink), garis: false),
      ],
    ),
  );
}
