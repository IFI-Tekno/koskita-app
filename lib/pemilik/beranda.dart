import 'package:flutter/material.dart';

import '../common/tabs.dart';
import '../core/format.dart';
import '../core/grafik.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'kamar.dart';
import 'laporan.dart';
import 'pengaturan.dart';
import 'shell.dart';

/// Beranda pemilik (Layar 4): tagihan terkumpul bulan ini dan daftar Perlu tindakan.
class BerandaPemilik extends StatefulWidget {
  final PemilikData d;
  const BerandaPemilik(this.d, {super.key});
  @override
  State<BerandaPemilik> createState() => _BerandaPemilikState();
}

class _BerandaPemilikState extends State<BerandaPemilik> {
  static final _diterbitkan = <String>{};

  /// Terbitkan tagihan bulan berjalan untuk setiap kamar terisi (ID tetap, jadi aman dipanggil berulang).
  void _terbitkan(List<Kamar> kamar) {
    final bulan = kunciBulan(DateTime.now());
    for (final k in kamar.where((k) => k.terisi)) {
      final key = idTagihan(k.id, bulan);
      if (_diterbitkan.add(key)) {
        Repo.pastikanTagihan(widget.d.kos, k, bulan).catchError((Object _) {
          _diterbitkan.remove(key);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final bulan = kunciBulan(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda Pemilik'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => buka(context, PengaturanPemilik(d)),
          ),
        ],
      ),
      body: Watch<List<Kamar>>(
        Repo.kamarKos(d.kos.id),
        id: 'kamar-kos/${d.kos.id}',
        builder: (context, kamar) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _terbitkan(kamar));
          return Watch<List<Tagihan>>(
            Repo.tagihanPemilik(d.u.uid),
            id: 'tagihan-pemilik/${d.u.uid}',
            builder: (context, tagihan) => Watch<List<Pembayaran>>(
              Repo.pembayaranPemilik(d.u.uid),
              id: 'bayar-pemilik/${d.u.uid}',
              builder: (context, bayar) => Watch<List<Pengajuan>>(
                Repo.pengajuanPemilik(d.u.uid),
                id: 'ajuan-pemilik/${d.u.uid}',
                builder: (context, ajuan) {
                  final ini = tagihan.where((t) => t.bulan == bulan).toList();
                  final cek = bayar.where((p) => p.status == StatusBayar.menunggu).toList();
                  final ajuanTunggu = ajuan.where((a) => a.menunggu).toList();
                  final nunggak = tagihan.where((t) => t.menunggak()).toList();
                  final kosong = kamar.where((k) => !k.terisi).toList();
                  final tabs = ShellTabs.of(context);
                  return BerandaPemilikKonten(
                    d: d,
                    bulan: bulan,
                    kamar: kamar,
                    tagihan: tagihan,
                    ini: ini,
                    cek: cek,
                    ajuanTunggu: ajuanTunggu,
                    nunggak: nunggak,
                    kosong: kosong,
                    keTab: (i) => tabs?.go(i),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Isi beranda pemilik, dipisah dari pengambilan data supaya bisa dirender di pengujian tampilan.
class BerandaPemilikKonten extends StatelessWidget {
  final PemilikData d;
  final String bulan;
  final List<Kamar> kamar;
  final List<Tagihan> tagihan;
  final List<Tagihan> ini;
  final List<Pembayaran> cek;
  final List<Pengajuan> ajuanTunggu;
  final List<Tagihan> nunggak;
  final List<Kamar> kosong;
  final void Function(int tab) keTab;
  const BerandaPemilikKonten({
    super.key,
    required this.d,
    required this.bulan,
    required this.kamar,
    required this.tagihan,
    required this.ini,
    required this.cek,
    required this.ajuanTunggu,
    required this.nunggak,
    required this.kosong,
    required this.keTab,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final target = ini.fold<int>(0, (a, t) => a + t.total);
    final terkumpul = ini.where((t) => t.lunas).fold<int>(0, (a, t) => a + t.total + t.dendaDibayar);
    final nLunas = ini.where((t) => t.lunas).length;
    final nMenunggu = ini.where((t) => t.status == StatusTagihan.menunggu).length;
    final nTerlambat = ini.where((t) => !t.lunas && t.status != StatusTagihan.menunggu && t.menunggak(now)).length;
    final nBelum = ini.length - nLunas - nMenunggu - nTerlambat;
    final pct = ini.isEmpty ? 0 : (nLunas * 100 / ini.length).round();

    final bulan6 = bulanTerakhir(bulan, 6);
    final masuk = pemasukanPerBulan(tagihan);
    final adaRiwayat = bulan6.any((b) => (masuk[b] ?? 0) > 0);

    return KView(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Muted('Halo, ${d.kos.namaPemilik}'),
              const SizedBox(height: 2),
              Text('${d.kos.nama} · ${kamar.length} kamar', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2)),
            ],
          ),
        ),
        // Fokus layar: berapa uang sewa bulan ini sudah masuk dan siapa yang belum.
        KCard.col(tint: true, [
          Eyebrow('Sewa ${namaBulan(bulan)} · jatuh tempo ${tglPendek(jatuhTempo(bulan, d.kos.tanggalJatuhTempo))}'),
          Amount(terkumpul),
          Muted('terkumpul dari ${rp(target)}'),
          const SizedBox(height: 4),
          DonutStatus(
            tengah: '$pct%',
            bawahTengah: 'lunas',
            segmen: [
              Segmen('Lunas', nLunas, WarnaGrafik.lunas),
              Segmen('Menunggu dicek', nMenunggu, WarnaGrafik.menunggu),
              Segmen('Belum bayar', nBelum, WarnaGrafik.belum),
              Segmen('Terlambat', nTerlambat, WarnaGrafik.terlambat),
            ],
          ),
        ]),
        Row(
          children: [
            Expanded(
              child: _Petak(
                ikon: Icons.people_outline,
                angka: '${kamar.length - kosong.length}',
                label: 'Penyewa',
                onTap: () => buka(context, DaftarPenyewa(d)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Petak(ikon: Icons.key_outlined, angka: '${kosong.length}', label: 'Kamar kosong', onTap: () => keTab(1)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Petak(
                ikon: Icons.table_chart_outlined,
                angka: 'Rekap',
                label: 'Keuangan',
                onTap: () => buka(context, LaporanKeuangan(d)),
              ),
            ),
          ],
        ),
        KCard.col([
          Row(
            children: [
              const Expanded(child: H3('Perlu tindakan')),
              if (cek.length + ajuanTunggu.length + nunggak.length > 0)
                KBadge('${cek.length + ajuanTunggu.length + nunggak.length} item', BadgeKind.warn),
            ],
          ),
          KList([
            KListItem(
              title: 'Pembayaran perlu dicek',
              subtitle: cek.isEmpty
                  ? 'Tidak ada'
                  : '${cek.where((p) => p.metode == 'transfer').length} bukti transfer, ${cek.where((p) => p.metode == 'tunai').length} bayar tunai',
              trailing: _angka(cek.length),
              chevron: true,
              onTap: () => keTab(2),
            ),
            KListItem(
              title: 'Pengajuan menunggu',
              subtitle: ajuanTunggu.isEmpty ? 'Tidak ada' : ajuanTunggu.map((a) => a.judul).toSet().join(', '),
              trailing: _angka(ajuanTunggu.length),
              chevron: true,
              onTap: () => keTab(3),
            ),
            KListItem(
              title: 'Penyewa menunggak',
              subtitle: nunggak.isEmpty
                  ? 'Tidak ada'
                  : nunggak.map((t) => '${t.tenantNama} (${namaBulanPendek(t.bulan)})').take(2).join(', '),
              trailing: _angka(nunggak.length),
              chevron: true,
              onTap: () => buka(context, DaftarPenyewa(d)),
            ),
          ]),
        ]),
        KCard.col([
          const H3('Uang sewa masuk, 6 bulan terakhir'),
          if (adaRiwayat)
            GrafikBatang(
              data: [for (final b in bulan6) (namaBulanPendek(b).split(' ').first, masuk[b] ?? 0)],
              sorot: bulan6.length - 1,
            )
          else
            const Muted('Grafik muncul setelah ada tagihan yang lunas.'),
          Center(child: KButton.quiet('Lihat rekap per bulan', onPressed: () => buka(context, LaporanKeuangan(d)))),
        ]),
      ],
    );
  }

  Widget _angka(int n) => n == 0
      ? const SizedBox.shrink()
      : Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: K.bad, borderRadius: BorderRadius.circular(999)),
          child: Text(
            '$n',
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        );
}

/// Petak ringkas yang bisa diketuk: angka besar dan labelnya.
class _Petak extends StatelessWidget {
  final IconData ikon;
  final String angka;
  final String label;
  final VoidCallback onTap;
  const _Petak({required this.ikon, required this.angka, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: K.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.rCard), side: const BorderSide(color: K.line)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(K.rCard),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, size: 20, color: K.secondary),
            const SizedBox(height: 10),
            Text(angka, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.3)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: K.muted)),
          ],
        ),
      ),
    ),
  );
}
