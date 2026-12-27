import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'pengajuan.dart';
import 'shell.dart';

/// Tab Kos Saya: info kamar, pengajuan pindah kamar dan paket wifi.
class KosSaya extends StatelessWidget {
  final PenyewaData d;
  const KosSaya(this.d, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kos Saya')),
    body: Watch<List<Pengajuan>>(
      Repo.pengajuanPenyewa(d.u.uid),
      id: 'ajuan-penyewa/${d.u.uid}',
      builder: (context, ajuan) => KView(
        children: [
          FotoPlaceholder('Foto ${d.kos.nama} belum diunggah'),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.kos.nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3)),
                    const SizedBox(height: 2),
                    Muted('Lantai ${d.kamar.lantai} · ${d.kos.alamat}'),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              KunciKamar(d.kamar.nomor, tinggi: 38),
            ],
          ),
          KCard.col([
            KvRows([
              KvRow('Sewa per bulan', rp(d.kamar.sewa)),
              KvRow('Air', rp(d.kamar.air)),
              KvRow('Wifi ${d.kamar.wifiMbps} Mbps', rp(d.kamar.wifiHarga)),
              if (d.u.bergabung != null) KvRow('Bergabung sejak', tgl(d.u.bergabung!)),
            ]),
            if (d.kamar.fasilitas.isNotEmpty) Muted('Fasilitas: ${d.kamar.fasilitas}'),
          ]),
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: KList([
              KListItem(
                title: 'Pindah kamar',
                subtitle: 'Ajukan pindah ke kamar lain',
                chevron: true,
                onTap: () => buka(context, PindahKamar(d)),
              ),
              KListItem(
                title: 'Paket wifi',
                subtitle: 'Saat ini ${d.kamar.wifiMbps} Mbps',
                chevron: true,
                onTap: () => buka(context, PaketWifiPenyewa(d)),
              ),
            ]),
          ),
          if (ajuan.isNotEmpty) ...[const H3('Pengajuanku'), for (final a in ajuan.take(6)) _KartuAjuan(a)],
        ],
      ),
    ),
  );
}

class _KartuAjuan extends StatelessWidget {
  final Pengajuan a;
  const _KartuAjuan(this.a);

  String get _detail => switch (a.jenis) {
    JenisPengajuan.keringanan =>
      '${a.detail['jenisKeringanan'] ?? ''}, bayar ${a.detail['tanggal'] is Timestamp ? tgl((a.detail['tanggal'] as Timestamp).toDate()) : '-'}',
    JenisPengajuan.pindah =>
      'Ke Kamar ${a.detail['kamarTujuanNomor']} mulai ${a.detail['tanggal'] is Timestamp ? tgl((a.detail['tanggal'] as Timestamp).toDate()) : '-'}',
    JenisPengajuan.wifi => '${a.detail['mbpsLama']} Mbps ke ${a.detail['mbps']} Mbps',
  };

  @override
  Widget build(BuildContext context) => KCard.col([
    Row(
      children: [
        Expanded(child: H3(a.judul)),
        switch (a.status) {
          'disetujui' => const KBadge('Disetujui', BadgeKind.ok),
          'ditolak' => const KBadge('Ditolak', BadgeKind.bad),
          _ => const KBadge('Menunggu', BadgeKind.warn),
        },
      ],
    ),
    Muted(_detail),
    if (a.status == 'ditolak' && a.alasanTolak.isNotEmpty)
      KBanner('Alasan: ${a.alasanTolak}', kind: BannerKind.bad, icon: Icons.info_outline),
    if (a.menunggu)
      KButton.danger(
        'Batalkan pengajuan',
        onPressed: () async {
          final ya = await konfirmasi(
            context,
            judul: 'Batalkan pengajuan?',
            isi: 'Pengajuan ${a.judul.toLowerCase()} akan dibatalkan.',
            ya: 'Ya, batalkan',
            tidak: 'Tidak, kembali',
            bahaya: true,
          );
          if (ya && context.mounted) {
            await jalankan(context, () => Repo.batalkanPengajuan(a.id), pesan: 'Membatalkan…');
          }
        },
      ),
  ]);
}

/// Pengajuan pindah kamar: pilih kamar tujuan yang kosong, lihat selisih biaya.
class PindahKamar extends StatefulWidget {
  final PenyewaData d;
  const PindahKamar(this.d, {super.key});
  @override
  State<PindahKamar> createState() => _PindahKamarState();
}

class _PindahKamarState extends State<PindahKamar> {
  String? tujuanId;
  DateTime tanggal = DateTime(DateTime.now().year, DateTime.now().month + 1, 1);
  late final tglCtrl = TextEditingController(text: tgl(tanggal));
  final alasan = TextEditingController();
  bool kirim = false;

  @override
  void dispose() {
    tglCtrl.dispose();
    alasan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(title: const Text('Pindah Kamar')),
      body: Watch<List<Kamar>>(
        Repo.kamarKos(d.kos.id),
        id: 'kamar-kos/${d.kos.id}',
        builder: (context, semua) {
          final kosong = semua.where((k) => !k.terisi).toList();
          final tujuan = kosong.where((k) => k.id == tujuanId).firstOrNull;
          final selisih = tujuan == null ? 0 : tujuan.sewa - d.kamar.sewa;
          return KView(
            children: [
              KCard.col([
                const Eyebrow('Kamar saat ini'),
                Row(
                  children: [
                    Expanded(
                      child: Text('Kamar ${d.kamar.nomor}, Lantai ${d.kamar.lantai}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text(rp(d.kamar.sewa), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                const Muted('per bulan'),
              ]),
              if (kosong.isEmpty)
                const KCard(child: Muted('Belum ada kamar kosong di kos ini.'))
              else
                KCard.col([
                  const Text('Kamar tujuan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  for (final k in kosong)
                    KChoice<String>(
                      value: k.id,
                      group: tujuanId,
                      onChanged: (v) => setState(() => tujuanId = v),
                      title: 'Kamar ${k.nomor}, Lantai ${k.lantai}',
                      subtitle: k.fasilitas,
                      trailing: rp(k.sewa),
                    ),
                  if (tujuan != null)
                    KBanner(
                      selisih == 0
                          ? 'Sewa sama dengan kamarmu sekarang.'
                          : 'Selisih sewa ${selisih > 0 ? '+' : '-'}${rp(selisih.abs())} per bulan, berlaku di tagihan setelah pindah.',
                      kind: selisih > 0 ? BannerKind.warn : BannerKind.ok,
                      icon: Icons.swap_horiz,
                    ),
                  KField(
                    label: 'Tanggal pindah',
                    controller: tglCtrl,
                    readOnly: true,
                    suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: K.muted),
                    onTap: () async {
                      final p = await showDatePicker(
                        context: context,
                        initialDate: tanggal,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 120)),
                      );
                      if (p != null) {
                        setState(() {
                          tanggal = p;
                          tglCtrl.text = tgl(p);
                        });
                      }
                    },
                  ),
                  KField(label: 'Alasan', controller: alasan, maxLines: 4),
                  KButton.primary(
                    'Ajukan pindah kamar',
                    busy: kirim,
                    onPressed: tujuan == null
                        ? null
                        : () async {
                            setState(() => kirim = true);
                            try {
                              await Repo.ajukan(d.u, d.kamar, JenisPengajuan.pindah, {
                                'kamarTujuanId': tujuan.id,
                                'kamarTujuanNomor': tujuan.nomor,
                                'sewaBaru': tujuan.sewa,
                                'selisih': selisih,
                                'tanggal': Timestamp.fromDate(tanggal),
                                'alasan': alasan.text.trim(),
                              });
                              if (!context.mounted) return;
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => PengajuanTerkirim(
                                    judul: 'Pengajuan pindah kamar terkirim',
                                    baris: [
                                      ('Kamar', 'Kamar ${d.kamar.nomor} ke Kamar ${tujuan.nomor}'),
                                      ('Tanggal pindah', tgl(tanggal)),
                                      ('Status', 'Menunggu Ibu Kos'),
                                    ],
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (context.mounted) {
                                setState(() => kirim = false);
                                toast(context, 'Gagal: $e');
                              }
                            }
                          },
                  ),
                ]),
              KCard(
                plain: true,
                child: Muted('Deposit tidak perlu dibayar lagi. Paket wifi ${d.kamar.wifiMbps} Mbps ikut pindah ke kamar baru.'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Pengajuan paket wifi 10, 20, atau 30 Mbps.
class PaketWifiPenyewa extends StatefulWidget {
  final PenyewaData d;
  const PaketWifiPenyewa(this.d, {super.key});
  @override
  State<PaketWifiPenyewa> createState() => _PaketWifiPenyewaState();
}

class _PaketWifiPenyewaState extends State<PaketWifiPenyewa> {
  late int pilih = widget.d.kos.paketWifi
      .firstWhere((p) => p.mbps != widget.d.kamar.wifiMbps, orElse: () => widget.d.kos.paketWifi.first)
      .mbps;
  bool kirim = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final paket = d.kos.paketWifi.firstWhere((p) => p.mbps == pilih);
    final sama = pilih == d.kamar.wifiMbps;
    return Scaffold(
      appBar: AppBar(title: const Text('Paket Wifi')),
      body: KView(
        children: [
          KCard.col([
            const Eyebrow('Paket saat ini'),
            Row(
              children: [
                Expanded(child: H2('${d.kamar.wifiMbps} Mbps')),
                Text(rp(d.kamar.wifiHarga), style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const Muted('per bulan'),
          ]),
          KCard.col([
            const H3('Pilih paket baru'),
            for (final p in d.kos.paketWifi)
              KChoice<int>(
                value: p.mbps,
                group: pilih,
                onChanged: (v) => setState(() => pilih = v),
                title: '${p.mbps} Mbps',
                subtitle: p.mbps == d.kamar.wifiMbps
                    ? 'Paket saat ini'
                    : (p.mbps > d.kamar.wifiMbps ? 'Naik kecepatan' : 'Turun kecepatan'),
                trailing: rp(p.harga),
              ),
            const Muted('Pengajuan dikirim ke Ibu Kos. Tagihan wifi menyesuaikan setelah disetujui.'),
            KButton.primary(
              sama ? 'Pilih paket lain' : 'Ajukan paket $pilih Mbps',
              busy: kirim,
              onPressed: sama
                  ? null
                  : () async {
                      setState(() => kirim = true);
                      try {
                        await Repo.ajukan(d.u, d.kamar, JenisPengajuan.wifi, {
                          'mbps': paket.mbps,
                          'harga': paket.harga,
                          'mbpsLama': d.kamar.wifiMbps,
                        });
                        if (!context.mounted) return;
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => PengajuanTerkirim(
                              judul: 'Pengajuan paket ${paket.mbps} Mbps terkirim',
                              baris: [
                                ('Jenis', 'Paket wifi ${paket.mbps} Mbps'),
                                ('Harga', '${rp(paket.harga)} per bulan'),
                                ('Berlaku', 'Tagihan bulan berikutnya'),
                              ],
                            ),
                          ),
                        );
                      } catch (e) {
                        if (context.mounted) {
                          setState(() => kirim = false);
                          toast(context, 'Gagal: $e');
                        }
                      }
                    },
            ),
          ]),
        ],
      ),
    );
  }
}
