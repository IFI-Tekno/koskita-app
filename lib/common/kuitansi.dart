import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/receipt.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Kuitansi digital, dipakai penyewa dan pemilik. Bisa diunduh atau dibagikan sebagai PDF.
class KuitansiScreen extends StatelessWidget {
  final String paymentId;
  final Kos kos;
  final Tagihan? tagihan;
  const KuitansiScreen({super.key, required this.paymentId, required this.kos, this.tagihan});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kuitansi')),
    body: Watch<Pembayaran?>(
      Repo.pembayaran(paymentId),
      id: paymentId,
      builder: (context, p) {
        if (p == null) return const GagalMuat('Kuitansi tidak ditemukan.');
        if (p.status != StatusBayar.lunas) {
          return const EmptyState(
            icon: Icons.hourglass_empty,
            title: 'Kuitansi belum terbit',
            sub: 'Kuitansi terbit setelah Ibu Kos menandai pembayaran lunas.',
          );
        }
        final t = tagihan;
        return KView(
          children: [
            KCard.col([
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'koskita.',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: K.accent, letterSpacing: -.3),
                    ),
                  ),
                  const KBadge('Lunas', BadgeKind.ok),
                ],
              ),
              const H2('Kuitansi pembayaran kos'),
              KvRows([
                KvRow('No. kuitansi', p.noKuitansi, eyebrow: true),
                KvRow('Diterima dari', p.tenantNama, eyebrow: true),
                KvRow('Untuk', 'Sewa kamar ${p.kamarNomor}, air, wifi ${namaBulanPendek(p.bulan)}', eyebrow: true),
                KvRow('Metode', p.namaMetode, eyebrow: true),
                KvRow('Tanggal', tgl(p.diputuskan ?? p.dibuat ?? DateTime.now()), eyebrow: true),
                if (t != null) ...[KvRow('Sewa kamar', rp(t.sewa)), KvRow('Air', rp(t.air)), KvRow('Wifi ${t.wifiMbps} Mbps', rp(t.wifi))],
                if (p.denda > 0) KvRow('Denda', rp(p.denda)),
                KvRow('Total dibayar', rp(p.jumlah), total: true),
              ]),
              Muted('Dikonfirmasi oleh ${kos.namaPemilik}, ${kos.nama}.'),
            ]),
            BtnRow([
              KButton.primary(
                'Unduh / bagikan PDF',
                icon: Icons.download_outlined,
                onPressed: () async {
                  try {
                    await Kuitansi.bagikan(p: p, t: t, namaKos: kos.nama, namaPemilik: kos.namaPemilik);
                  } catch (e) {
                    if (context.mounted) toast(context, 'Gagal membuat PDF: $e');
                  }
                },
              ),
            ]),
          ],
        );
      },
    ),
  );
}
