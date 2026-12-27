import 'package:flutter/material.dart';

import '../common/kuitansi.dart';
import '../core/format.dart';
import '../core/grafik.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/widgets.dart';
import 'bayar.dart';
import 'shell.dart';

enum _Filter { semua, lunas, menunggu, ditolak }

/// Riwayat pembayaran penyewa (Layar 6): filter Semua, Lunas, Menunggu, Ditolak.
class RiwayatPenyewa extends StatefulWidget {
  final PenyewaData d;
  const RiwayatPenyewa(this.d, {super.key});
  @override
  State<RiwayatPenyewa> createState() => _RiwayatPenyewaState();
}

class _RiwayatPenyewaState extends State<RiwayatPenyewa> {
  _Filter f = _Filter.semua;

  bool _cocok(Tagihan t) => switch (f) {
    _Filter.semua => true,
    _Filter.lunas => t.status == StatusTagihan.lunas,
    _Filter.menunggu => t.status == StatusTagihan.menunggu,
    _Filter.ditolak => t.status == StatusTagihan.ditolak,
  };

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: Watch<List<Tagihan>>(
        Repo.tagihanPenyewa(d.u.uid),
        id: 'riwayat/${d.u.uid}',
        builder: (context, semua) => Watch<List<Pembayaran>>(
          Repo.pembayaranPenyewa(d.u.uid),
          id: 'bayar-penyewa/${d.u.uid}',
          builder: (context, bayar) {
            final byId = {for (final p in bayar) p.id: p};
            final list = semua.where(_cocok).toList();
            return KView(
              children: [
                if (semua.isNotEmpty) KetepatanBayar(semua, bulanIni: d.bulanIni),
                KSeg<_Filter>(
                  options: const [
                    (_Filter.semua, 'Semua'),
                    (_Filter.lunas, 'Lunas'),
                    (_Filter.menunggu, 'Menunggu'),
                    (_Filter.ditolak, 'Ditolak'),
                  ],
                  value: f,
                  onChanged: (v) => setState(() => f = v),
                ),
                if (list.isEmpty)
                  EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: f == _Filter.semua ? 'Belum ada riwayat pembayaran' : 'Tidak ada pembayaran di filter ini',
                    sub: f == _Filter.semua ? 'Pembayaran pertamamu akan tampil di sini.' : 'Coba pilih Semua.',
                  )
                else
                  KCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: KList([
                      for (final t in list)
                        KListItem(
                          title: namaBulan(t.bulan),
                          subtitle: _sub(t, t.paymentId == null ? null : byId[t.paymentId]),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                rp(t.lunas ? t.total + t.dendaDibayar : t.totalDenganDenda()),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                              const SizedBox(height: 4),
                              badgeTagihan(t),
                            ],
                          ),
                          onTap: () => buka(context, DetailTagihan(d, t)),
                        ),
                    ]),
                  ),
                const Muted('Ketuk satu baris untuk melihat detail, bukti, dan kuitansi.'),
              ],
            );
          },
        ),
      ),
    );
  }

  String _sub(Tagihan t, Pembayaran? p) {
    final bagian = <String>['Jatuh tempo ${tglPendek(t.jatuhTempo)}'];
    if (p != null) bagian.add(p.namaMetode);
    if (t.lunas && t.dibayarPada != null) bagian.add('dibayar ${tglPendek(t.dibayarPada!)}');
    final denda = t.lunas ? t.dendaDibayar : t.denda();
    if (denda > 0) bagian.add('denda ${rp(denda)}');
    return bagian.join(' · ');
  }
}

/// Detail satu tagihan: rincian, semua pembayaran beserta bukti, dan kuitansi.
class DetailTagihan extends StatelessWidget {
  final PenyewaData d;
  final Tagihan awal;
  const DetailTagihan(this.d, this.awal, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Pembayaran')),
    body: Watch<Tagihan?>(
      Repo.tagihan(awal.id),
      id: awal.id,
      builder: (context, tNow) {
        final t = tNow ?? awal;
        return Watch<List<Pembayaran>>(
          Repo.pembayaranTagihan(t.id, 'tenantId', d.u.uid),
          id: 'bayar-tagihan/${t.id}',
          builder: (context, bayar) => KView(
            children: [
              KCard.col([
                Row(
                  children: [
                    Expanded(child: H2(namaBulan(t.bulan))),
                    badgeTagihan(t),
                  ],
                ),
                Amount(t.lunas ? t.total + t.dendaDibayar : t.totalDenganDenda(), small: true),
                StatusStepper(t),
                RincianTagihan(t),
              ]),
              if (bayar.isEmpty)
                const KCard(child: Muted('Belum ada pembayaran untuk tagihan ini.'))
              else
                for (final p in bayar) _KartuBayar(p),
              if (t.lunas && t.paymentId != null)
                KButton.primary(
                  'Lihat kuitansi',
                  onPressed: () => buka(context, KuitansiScreen(paymentId: t.paymentId!, kos: d.kos, tagihan: t)),
                )
              else if (t.status == StatusTagihan.terbit || t.status == StatusTagihan.ditolak)
                KButton.primary('Bayar tagihan', onPressed: () => buka(context, MetodeBayar(d, t))),
            ],
          ),
        );
      },
    ),
  );
}

class _KartuBayar extends StatelessWidget {
  final Pembayaran p;
  const _KartuBayar(this.p);

  @override
  Widget build(BuildContext context) => KCard.col([
    Row(
      children: [
        Expanded(child: H3(p.namaMetode)),
        badgeBayar(p),
      ],
    ),
    KvRows([
      KvRow('Nominal', rp(p.jumlah), eyebrow: true),
      if (p.denda > 0) KvRow('Termasuk denda', rp(p.denda), eyebrow: true),
      if (p.dibuat != null) KvRow('Dikirim', tglJam(p.dibuat!), eyebrow: true),
      if (p.tanggalTransfer != null) KvRow('Tanggal transfer', tgl(p.tanggalTransfer!), eyebrow: true),
      if (p.diputuskan != null && p.status != StatusBayar.menunggu)
        KvRow(p.status == StatusBayar.lunas ? 'Dikonfirmasi' : 'Ditolak', tglJam(p.diputuskan!), eyebrow: true),
    ]),
    if (p.status == StatusBayar.ditolak && p.alasan.isNotEmpty)
      KBanner('Alasan: ${p.alasan}', kind: BannerKind.bad, icon: Icons.info_outline),
    if (p.foto != null)
      GestureDetector(
        onTap: () => lihatFoto(context, p.foto!),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(p.foto!, height: 140, width: double.infinity, fit: BoxFit.cover),
        ),
      ),
  ]);
}

/// Diagram "Seberapa tepat waktu aku membayar?": enam bulan terakhir, satu kotak per bulan.
class KetepatanBayar extends StatelessWidget {
  final List<Tagihan> semua;
  final String bulanIni;
  const KetepatanBayar(this.semua, {super.key, required this.bulanIni});

  @override
  Widget build(BuildContext context) {
    final bulan = bulanTerakhir(bulanIni, 6);
    final per = {for (final t in semua) t.bulan: t};
    final isi = [for (final b in bulan) (namaBulanPendek(b).split(' ').first, per[b] == null ? null : ketepatan(per[b]!))];
    final selesai = isi.where((e) => e.$2 != null && e.$2 != Ketepatan.belum).length;
    final tepat = isi.where((e) => e.$2 == Ketepatan.tepat).length;
    return KCard.col([
      const H3('Ketepatan bayar, 6 bulan terakhir'),
      Muted(selesai == 0 ? 'Belum ada tagihan yang selesai dibayar.' : 'Tepat waktu $tepat dari $selesai tagihan yang sudah dibayar.'),
      const SizedBox(height: 2),
      StripKetepatan(bulan: isi),
    ]);
  }
}
