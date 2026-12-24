import 'package:flutter/material.dart';

import '../common/tabs.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/widgets.dart';
import 'bayar.dart';
import 'pengajuan.dart';
import 'riwayat.dart';
import 'shell.dart';

/// Tab Tagihan: rincian tagihan bulan berjalan, aturan denda, dan tagihan lain yang belum lunas.
class TagihanPenyewa extends StatelessWidget {
  final PenyewaData d;
  const TagihanPenyewa(this.d, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tagihan & Info')),
    body: Watch<List<Tagihan>>(
      Repo.tagihanPenyewa(d.u.uid),
      id: 'tagihan-penyewa/${d.u.uid}',
      builder: (context, semua) {
        final ini = semua.where((t) => t.bulan == d.bulanIni).firstOrNull;
        final lain = semua.where((t) => t.bulan != d.bulanIni && !t.lunas).toList();
        return KView(
          children: [
            if (ini == null)
              const KCard(child: Muted('Tagihan bulan ini belum terbit. Buka Beranda untuk memuat tagihan terbaru.'))
            else ...[
              KCard.col([
                Row(
                  children: [
                    Expanded(child: H2(namaBulan(ini.bulan))),
                    badgeTagihan(ini),
                  ],
                ),
                Muted('Jatuh tempo ${tgl(ini.jatuhTempo)}'),
                StatusStepper(ini),
                RincianTagihan(ini),
              ]),
              KCard.col([
                const H3('Aturan denda'),
                Muted(
                  'Masa tenggang ${ini.masaTenggang} hari setelah jatuh tempo. Setelahnya denda ${rp(ini.dendaPerHari)} per hari, '
                  'sesuai aturan Ibu Kos. Denda dihitung otomatis saat kamu membayar.',
                ),
              ]),
              BtnRow([
                if (ini.status == StatusTagihan.terbit || ini.status == StatusTagihan.ditolak) ...[
                  KButton.primary('Bayar Tagihan', onPressed: () => buka(context, MetodeBayar(d, ini))),
                  if (ini.status == StatusTagihan.terbit)
                    KButton.secondary('Ajukan keringanan', onPressed: () => buka(context, AjukanKeringanan(d, ini))),
                ] else
                  KButton.secondary('Lihat ringkasan di Beranda', onPressed: () => ShellTabs.of(context)?.go(0)),
              ]),
            ],
            if (lain.isNotEmpty)
              KCard.col([
                const H3('Tagihan lain belum lunas'),
                KList([
                  for (final t in lain)
                    KListItem(
                      title: namaBulan(t.bulan),
                      subtitle: 'Jatuh tempo ${tgl(t.jatuhTempo)}',
                      trailing: badgeTagihan(t),
                      chevron: true,
                      onTap: () => buka(context, DetailTagihan(d, t)),
                    ),
                ]),
              ]),
          ],
        );
      },
    ),
  );
}
