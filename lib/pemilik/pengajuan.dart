import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';

DateTime? _tgl(dynamic v) => v is Timestamp ? v.toDate() : null;

String ringkasPengajuan(Pengajuan a) => switch (a.jenis) {
  JenisPengajuan.keringanan =>
    '${a.detail['jenisKeringanan'] ?? 'Keringanan'}, bayar ${_tgl(a.detail['tanggal']) != null ? tglPendek(_tgl(a.detail['tanggal'])!) : '-'}',
  JenisPengajuan.pindah =>
    'Ke Kamar ${a.detail['kamarTujuanNomor']} mulai ${_tgl(a.detail['tanggal']) != null ? tglPendek(_tgl(a.detail['tanggal'])!) : '-'}',
  JenisPengajuan.wifi => '${a.detail['mbpsLama']} Mbps ke ${a.detail['mbps']} Mbps',
};

KBadge badgeAjuan(Pengajuan a) => switch (a.status) {
  'disetujui' => const KBadge('Disetujui', BadgeKind.ok),
  'ditolak' => const KBadge('Ditolak', BadgeKind.bad),
  _ => const KBadge('Menunggu', BadgeKind.warn),
};

/// Tab Pengajuan pemilik: Menunggu / Sudah diputuskan.
class PengajuanPemilik extends StatefulWidget {
  final PemilikData d;
  const PengajuanPemilik(this.d, {super.key});
  @override
  State<PengajuanPemilik> createState() => _PengajuanPemilikState();
}

class _PengajuanPemilikState extends State<PengajuanPemilik> {
  bool menunggu = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pengajuan')),
    body: Watch<List<Pengajuan>>(
      Repo.pengajuanPemilik(widget.d.u.uid),
      id: 'ajuan-pemilik/${widget.d.u.uid}',
      builder: (context, semua) {
        final tunggu = semua.where((a) => a.menunggu).toList();
        final putus = semua.where((a) => !a.menunggu).toList();
        final list = menunggu ? tunggu : putus;
        return KView(
          children: [
            KSeg<bool>(
              options: [(true, 'Menunggu ${tunggu.length}'), (false, 'Sudah diputuskan ${putus.length}')],
              value: menunggu,
              onChanged: (v) => setState(() => menunggu = v),
            ),
            if (list.isEmpty)
              EmptyState(
                icon: Icons.schedule,
                title: menunggu ? 'Tidak ada pengajuan menunggu' : 'Belum ada keputusan',
                sub: menunggu
                    ? 'Pengajuan baru dari penyewa akan tampil di sini.'
                    : 'Pengajuan yang disetujui atau ditolak tampil di sini.',
              )
            else
              KCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: KList([
                  for (final a in list)
                    KListItem(
                      title: '${a.judul} · ${a.tenantNama}',
                      subtitle: 'Kamar ${a.kamarNomor} · ${ringkasPengajuan(a)}',
                      trailing: badgeAjuan(a),
                      onTap: () => buka(context, DetailPengajuan(widget.d, a)),
                    ),
                ]),
              ),
          ],
        );
      },
    ),
  );
}

/// Detail pengajuan dengan tombol Setujui dan Tolak.
class DetailPengajuan extends StatelessWidget {
  final PemilikData d;
  final Pengajuan a;
  const DetailPengajuan(this.d, this.a, {super.key});

  @override
  Widget build(BuildContext context) {
    final det = a.detail;
    final tanggal = _tgl(det['tanggal']);
    return Scaffold(
      appBar: AppBar(title: Text('Detail ${a.judul}')),
      body: KView(
        children: [
          KCard.col([
            if (a.dibuat != null) Eyebrow('diajukan ${tglJam(a.dibuat!)}'),
            Row(
              children: [
                Expanded(child: H2(a.judul)),
                badgeAjuan(a),
              ],
            ),
            Muted('${a.tenantNama} · Kamar ${a.kamarNomor}'),
          ]),
          KCard(
            child: KvRows([
              ...switch (a.jenis) {
                JenisPengajuan.keringanan => [
                  KvRow('Jenis', '${det['jenisKeringanan'] ?? '-'}', eyebrow: true),
                  if (det['bulan'] != null) KvRow('Tagihan', namaBulan(det['bulan'] as String), eyebrow: true),
                  if (tanggal != null) KvRow('Usulan bayar', tgl(tanggal), eyebrow: true),
                  if (det['nominalSekarang'] != null)
                    KvRow('Bisa dibayar sekarang', rp((det['nominalSekarang'] as num).toInt()), eyebrow: true),
                ],
                JenisPengajuan.pindah => [
                  KvRow('Dari', 'Kamar ${a.kamarNomor}', eyebrow: true),
                  KvRow('Ke', 'Kamar ${det['kamarTujuanNomor']}', eyebrow: true),
                  if (tanggal != null) KvRow('Tanggal pindah', tgl(tanggal), eyebrow: true),
                  if (det['sewaBaru'] != null) KvRow('Sewa baru', rp((det['sewaBaru'] as num).toInt()), eyebrow: true),
                  if (det['selisih'] != null) KvRow('Selisih per bulan', rp((det['selisih'] as num).toInt()), eyebrow: true),
                ],
                JenisPengajuan.wifi => [
                  KvRow('Paket', '${det['mbpsLama']} Mbps ke ${det['mbps']} Mbps', eyebrow: true),
                  KvRow('Wifi per bulan', rp((det['harga'] as num? ?? 0).toInt()), eyebrow: true),
                  const KvRow('Berlaku mulai', 'Tagihan berikutnya', eyebrow: true),
                ],
              },
            ]),
          ),
          if ((det['alasan'] as String?)?.isNotEmpty == true)
            KCard.col([const Eyebrow('Alasan dari penyewa'), Text(det['alasan'] as String)]),
          if (a.jenis == JenisPengajuan.keringanan && tanggal != null)
            KBanner(
              'Jika disetujui, denda tidak dihitung sampai ${tgl(tanggal)}. Lewat dari itu, denda ${rp(d.kos.dendaPerHari)} per hari berlaku.',
            ),
          if (a.status == 'ditolak' && a.alasanTolak.isNotEmpty)
            KBanner('Ditolak: ${a.alasanTolak}', kind: BannerKind.bad, icon: Icons.info_outline),
          if (a.menunggu)
            BtnRow([
              KButton.primary(
                'Setujui',
                onPressed: () async {
                  final ya = await konfirmasi(context, judul: 'Setujui pengajuan?', isi: _akibat(), ya: 'Setujui');
                  if (!ya || !context.mounted) return;
                  final ok = await jalankan(context, () => Repo.setujui(a), pesan: 'Menyimpan…');
                  if (ok && context.mounted) {
                    toast(context, 'Pengajuan disetujui, penyewa diberi tahu.');
                    Navigator.pop(context);
                  }
                },
              ),
              KButton.danger(
                'Tolak',
                onPressed: () async {
                  final alasan = await _mintaAlasan(context);
                  if (alasan == null || !context.mounted) return;
                  final ok = await jalankan(context, () => Repo.tolakPengajuan(a, alasan), pesan: 'Mengirim…');
                  if (ok && context.mounted) {
                    toast(context, 'Penolakan terkirim ke penyewa.');
                    Navigator.pop(context);
                  }
                },
              ),
            ]),
        ],
      ),
    );
  }

  String _akibat() => switch (a.jenis) {
    JenisPengajuan.keringanan => 'Denda tagihan ditangguhkan sampai tanggal yang diusulkan.',
    JenisPengajuan.pindah => '${a.tenantNama} dipindahkan ke Kamar ${a.detail['kamarTujuanNomor']}. Kamar ${a.kamarNomor} menjadi kosong.',
    JenisPengajuan.wifi => 'Paket wifi Kamar ${a.kamarNomor} menjadi ${a.detail['mbps']} Mbps mulai tagihan berikutnya.',
  };

  Future<String?> _mintaAlasan(BuildContext context) async {
    final c = TextEditingController();
    final r = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: K.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: gap([
            const H2('Alasan penolakan'),
            const Muted('Penyewa menerima alasan ini di aplikasi.'),
            KField(label: 'Alasan', controller: c, maxLines: 3),
            KButton.primary(
              'Kirim penolakan',
              onPressed: () {
                if (c.text.trim().isEmpty) return;
                Navigator.pop(ctx, c.text.trim());
              },
            ),
          ], 12),
        ),
      ),
    );
    return r;
  }
}
