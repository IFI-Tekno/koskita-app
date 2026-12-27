import 'package:flutter/material.dart';

import '../common/kuitansi.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/reminders.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'bayar.dart';
import 'pengajuan.dart';
import 'pengaturan.dart';
import 'riwayat.dart';
import 'shell.dart';

/// Beranda penyewa (Layar 2): tagihan bulan berjalan, indikator 4 tahap, info jatuh tempo, Bayar Sekarang.
class BerandaPenyewa extends StatefulWidget {
  final PenyewaData d;
  const BerandaPenyewa(this.d, {super.key});
  @override
  State<BerandaPenyewa> createState() => _BerandaPenyewaState();
}

class _BerandaPenyewaState extends State<BerandaPenyewa> {
  StatusTagihan? _statusLama;
  String? _jadwalTerakhir;
  bool _diterbitkan = false;

  void _terbitkan() {
    if (_diterbitkan) return;
    _diterbitkan = true;
    // Tagihan bulan ini belum ada (awal bulan): terbitkan dari tarif kamar.
    Repo.pastikanTagihan(widget.d.kos, widget.d.kamar, widget.d.bulanIni).catchError((_) {});
  }

  void _pantau(Tagihan t) {
    final lama = _statusLama;
    _statusLama = t.status;
    // Jadwalkan ulang pengingat hanya kalau tagihan, status, atau keringanannya berubah.
    final kunci = '${t.id}|${t.status}|${t.ditangguhkanSampai}';
    final jadwalUlang = kunci != _jadwalTerakhir;
    _jadwalTerakhir = kunci;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (jadwalUlang) await Pengingat.jadwalkan(t);
      if (lama == StatusTagihan.menunggu && t.status != lama) {
        final s = await PengaturanPengingat.muat();
        if (!s.statusBayar) return;
        if (t.lunas) {
          await Pengingat.tampilkan(
            2001,
            'Pembayaran diterima',
            'Tagihan ${namaBulan(t.bulan)} sudah lunas. Kuitansi tersimpan di Riwayat.',
          );
        } else if (t.status == StatusTagihan.ditolak) {
          await Pengingat.tampilkan(2002, 'Bukti pembayaran ditolak', 'Buka KosKita untuk melihat alasan dari Ibu Kos.');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => buka(context, PengaturanPenyewa(d)),
          ),
        ],
      ),
      body: Watch<List<Tagihan>>(
        Repo.tagihanPenyewa(d.u.uid),
        id: 'tagihan-penyewa/${d.u.uid}',
        builder: (context, semua) {
          final t = semua.where((x) => x.bulan == d.bulanIni).firstOrNull;
          if (t == null) {
            _terbitkan();
            return const Memuat();
          }
          _pantau(t);
          return BerandaKonten(d: d, t: t);
        },
      ),
    );
  }
}

/// Isi beranda penyewa untuk satu tagihan. Dipisah supaya bisa dirender di pengujian tampilan.
class BerandaKonten extends StatelessWidget {
  final PenyewaData d;
  final Tagihan t;
  const BerandaKonten({super.key, required this.d, required this.t});

  @override
  Widget build(BuildContext context) {
    return KView(
      children: [
        // Kepala beranda: sapaan dan label kunci kamar (motif KosKita), tanpa kartu.
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Muted('Halo, ${namaDepan(d.u.nama)}'),
                    const SizedBox(height: 2),
                    Text(
                      '${d.kos.nama} · Lantai ${d.kamar.lantai}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2),
                    ),
                  ],
                ),
              ),
              KunciKamar(d.kamar.nomor, tinggi: 38),
            ],
          ),
        ),
        KCard.col(tint: true, [
          Row(
            children: [
              Expanded(child: Eyebrow('Total tagihan ${namaBulan(t.bulan)}')),
              badgeTagihan(t),
            ],
          ),
          Amount(t.totalDenganDenda()),
          Muted('Jatuh tempo ${tgl(t.jatuhTempo)}'),
          StatusStepper(t),
          RincianTagihan(t),
        ]),
        _banner(t),
        ..._aksi(context, t),
        KCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: KListItem(
            leading: const Icon(Icons.notifications_none, color: K.secondary),
            title: 'Atur pengingat',
            subtitle: 'Kapan pengingat jatuh tempo muncul di ponselmu',
            chevron: true,
            onTap: () => buka(context, const NotifPenyewa()),
          ),
        ),
      ],
    );
  }

  Widget _banner(Tagihan t) {
    if (t.lunas) return const KBanner('Tagihan bulan ini sudah lunas. Terima kasih!', kind: BannerKind.ok, icon: Icons.check);
    if (t.status == StatusTagihan.menunggu) {
      return const KBanner('Pembayaranmu sedang menunggu konfirmasi Ibu Kos. Status berubah otomatis setelah dicek.');
    }
    final now = DateTime.now();
    if (t.ditangguhkanSampai != null) {
      final denda = t.denda(now);
      return KBanner(
        denda > 0
            ? 'Lewat dari keringanan ${tgl(t.ditangguhkanSampai!)}. Denda saat ini ${rp(denda)}.'
            : 'Keringanan disetujui: denda ditangguhkan sampai ${tgl(t.ditangguhkanSampai!)}.',
        kind: denda > 0 ? BannerKind.bad : BannerKind.ok,
        icon: Icons.event_available_outlined,
      );
    }
    final sisa = sisaHari(t.jatuhTempo, now);
    final denda = t.denda(now);
    if (denda > 0) {
      return KBanner(
        'Terlambat ${-sisa} hari. Denda saat ini ${rp(denda)} (${rp(t.dendaPerHari)} per hari setelah masa tenggang).',
        kind: BannerKind.bad,
        icon: Icons.error_outline,
      );
    }
    if (sisa < 0) {
      return KBanner(
        'Lewat ${-sisa} hari dari jatuh tempo. Masa tenggang tersisa ${t.masaTenggang + sisa} hari, '
        'setelahnya denda ${rp(t.dendaPerHari)} per hari.',
      );
    }
    final kapan = sisa == 0 ? 'Jatuh tempo hari ini.' : 'Jatuh tempo $sisa hari lagi.';
    return KBanner('$kapan Masa tenggang ${t.masaTenggang} hari. Setelahnya denda ${rp(t.dendaPerHari)} per hari.');
  }

  List<Widget> _aksi(BuildContext context, Tagihan t) {
    switch (t.status) {
      case StatusTagihan.terbit:
        return [
          BtnRow([
            KButton.primary('Bayar Sekarang', onPressed: () => buka(context, MetodeBayar(d, t))),
            Center(child: KButton.quiet('Ajukan keringanan', onPressed: () => buka(context, AjukanKeringanan(d, t)))),
          ]),
        ];
      case StatusTagihan.menunggu:
        return [KButton.secondary('Lihat status pembayaran', onPressed: () => buka(context, DetailTagihan(d, t)))];
      case StatusTagihan.ditolak:
        return [KButton.primary('Lihat alasan dari Ibu Kos', onPressed: () => buka(context, BuktiDitolak(d, t)))];
      case StatusTagihan.lunas:
        return [
          KButton.secondary(
            'Lihat kuitansi',
            onPressed: () {
              if (t.paymentId != null) buka(context, KuitansiScreen(paymentId: t.paymentId!, kos: d.kos, tagihan: t));
            },
          ),
        ];
    }
  }
}
