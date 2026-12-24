import 'package:flutter/material.dart';

import '../common/tabs.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'kamar.dart';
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
                  final target = ini.fold<int>(0, (a, t) => a + t.total);
                  final terkumpul = ini.where((t) => t.lunas).fold<int>(0, (a, t) => a + t.total + t.dendaDibayar);
                  final lunas = ini.where((t) => t.lunas).length;
                  final pct = target == 0 ? 0.0 : (terkumpul / target).clamp(0.0, 1.0);
                  final cek = bayar.where((p) => p.status == StatusBayar.menunggu).toList();
                  final ajuanTunggu = ajuan.where((a) => a.menunggu).toList();
                  final nunggak = tagihan.where((t) => t.menunggak()).toList();
                  final kosong = kamar.where((k) => !k.terisi).toList();
                  final tabs = ShellTabs.of(context);
                  return KView(
                    children: [
                      KCard.col([
                        Eyebrow('Halo, ${d.kos.namaPemilik}'),
                        Row(
                          children: [
                            Expanded(
                              child: Text(d.kos.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            Muted('${kamar.length} kamar'),
                          ],
                        ),
                      ]),
                      KCard.col(tint: true, [
                        Eyebrow('Tagihan ${namaBulan(bulan)} / jatuh tempo ${tglPendek(jatuhTempo(bulan, d.kos.tanggalJatuhTempo))}'),
                        Amount(terkumpul),
                        Muted('terkumpul dari ${rp(target)}'),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(value: pct, minHeight: 8, backgroundColor: K.tintLine, color: K.accent),
                        ),
                        Muted('$lunas dari ${ini.length} penyewa sudah lunas.'),
                      ]),
                      KCard.col([
                        Row(
                          children: [
                            const Expanded(child: H3('Perlu tindakan')),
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
                            onTap: () => tabs?.go(2),
                          ),
                          KListItem(
                            title: 'Pengajuan menunggu',
                            subtitle: ajuanTunggu.isEmpty ? 'Tidak ada' : ajuanTunggu.map((a) => a.judul).toSet().join(', '),
                            trailing: _angka(ajuanTunggu.length),
                            chevron: true,
                            onTap: () => tabs?.go(3),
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
                          KListItem(
                            title: 'Kamar kosong',
                            subtitle: kosong.isEmpty ? 'Semua kamar terisi' : kosong.map((k) => 'Kamar ${k.nomor}').take(3).join(', '),
                            trailing: _angka(kosong.length),
                            chevron: true,
                            onTap: () => tabs?.go(1),
                          ),
                        ]),
                      ]),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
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
