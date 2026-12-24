import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/chat.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/photo.dart';
import '../core/reminders.dart';
import '../core/repo.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';

/// Pengaturan penyewa (ikon roda gigi di Beranda).
class PengaturanPenyewa extends StatelessWidget {
  final PenyewaData d;
  const PengaturanPenyewa(this.d, {super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().profile ?? d.u;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: KView(
        children: [
          KCard(
            child: Row(
              children: [
                KAvatar(inisial(u.nama), size: 48, foto: u.foto),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Muted(tampilWa(u.wa)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah profil',
                  icon: const Icon(Icons.edit_outlined, color: K.secondary),
                  onPressed: () => buka(context, ProfilPenyewa(d)),
                ),
              ],
            ),
          ),
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: KList([
              KListItem(
                title: 'Profil & data diri',
                subtitle: 'Nama, foto, kampus',
                chevron: true,
                onTap: () => buka(context, ProfilPenyewa(d)),
              ),
              KListItem(
                title: 'Notifikasi & pengingat',
                subtitle: 'Kapan pengingat jatuh tempo muncul',
                chevron: true,
                onTap: () => buka(context, const NotifPenyewa()),
              ),
              KListItem(
                title: 'Bantuan',
                subtitle: 'Pertanyaan umum dan kontak',
                chevron: true,
                onTap: () => buka(context, BantuanPenyewa(d)),
              ),
            ]),
          ),
          KButton.danger(
            'Keluar',
            icon: Icons.logout,
            onPressed: () async {
              final ya = await konfirmasi(
                context,
                judul: 'Keluar dari KosKita?',
                isi: 'Kamu harus masuk lagi untuk melihat tagihan.',
                ya: 'Keluar',
                tidak: 'Tidak, kembali',
                bahaya: true,
              );
              if (ya && context.mounted) {
                keAwal(context);
                await Repo.keluar();
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Ubah profil: foto (kamera/galeri), nama, kampus. Nomor WA tidak bisa diubah karena dipakai untuk masuk.
class ProfilPenyewa extends StatefulWidget {
  final PenyewaData d;
  const ProfilPenyewa(this.d, {super.key});
  @override
  State<ProfilPenyewa> createState() => _ProfilPenyewaState();
}

class _ProfilPenyewaState extends State<ProfilPenyewa> {
  late final nama = TextEditingController(text: widget.d.u.nama);
  late final kampus = TextEditingController(text: widget.d.u.kampus);
  late final wa = TextEditingController(text: tampilWa(widget.d.u.wa));

  @override
  void dispose() {
    nama.dispose();
    kampus.dispose();
    wa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().profile ?? widget.d.u;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Data Diri')),
      body: KView(
        children: [
          KCard.col(align: CrossAxisAlignment.center, [
            Center(child: KAvatar(inisial(u.nama), size: 72, foto: u.foto)),
            Center(
              child: Text('Penyewa Kamar ${widget.d.kamar.nomor}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Center(child: Muted(widget.d.kos.nama)),
            KButton.secondary(
              'Ganti foto',
              icon: Icons.photo_camera_outlined,
              onPressed: () async {
                final f = await PhotoPicker.pilih(context, judul: 'Ganti foto profil');
                if (f != null && context.mounted) {
                  await jalankan(context, () => Repo.ubahProfil(foto: f), pesan: 'Menyimpan foto…');
                }
              },
            ),
          ]),
          KCard.col([
            KField(label: 'Nama lengkap', controller: nama),
            KField(label: 'Nomor WhatsApp', controller: wa, readOnly: true, helper: 'Dipakai untuk masuk, tidak bisa diubah.'),
            KField(label: 'Kampus atau tempat kerja', controller: kampus),
            KButton.primary(
              'Simpan perubahan',
              onPressed: () async {
                if (nama.text.trim().length < 2) {
                  toast(context, 'Nama tidak boleh kosong.');
                  return;
                }
                final ok = await jalankan(context, () => Repo.ubahProfil(nama: nama.text.trim(), kampus: kampus.text.trim()));
                if (ok && context.mounted) {
                  toast(context, 'Data diri tersimpan.');
                  Navigator.pop(context);
                }
              },
            ),
          ]),
        ],
      ),
    );
  }
}

/// Notifikasi & pengingat (disimpan lokal dengan shared_preferences).
class NotifPenyewa extends StatefulWidget {
  const NotifPenyewa({super.key});
  @override
  State<NotifPenyewa> createState() => _NotifPenyewaState();
}

class _NotifPenyewaState extends State<NotifPenyewa> {
  PengaturanPengingat? s;

  @override
  void initState() {
    super.initState();
    PengaturanPengingat.muat().then((v) {
      if (mounted) setState(() => s = v);
    });
  }

  Future<void> _ubah(void Function(PengaturanPengingat) f) async {
    final v = s!;
    setState(() => f(v));
    await v.simpan();
    if (v.aktif) await Pengingat.mintaIzin();
    // Jadwalkan ulang pengingat untuk tagihan bulan ini dengan pengaturan baru.
    try {
      await Pengingat.jadwalkan(await Repo.tagihanBulanIni(Repo.uid));
    } catch (_) {}
    if (mounted) toast(context, 'Pengaturan pengingat tersimpan.');
  }

  @override
  Widget build(BuildContext context) {
    final v = s;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi & Pengingat')),
      body: v == null
          ? const Memuat()
          : KView(
              children: [
                KCard.col([
                  const H3('Pengingat tagihan'),
                  ToggleRow(
                    title: 'Pengingat jatuh tempo',
                    sub: 'Notifikasi sebelum tanggal jatuh tempo',
                    value: v.aktif,
                    onChanged: (x) => _ubah((s) => s.aktif = x),
                  ),
                  ToggleRow(
                    title: '3 hari sebelum',
                    sub: 'Pengingat pertama',
                    value: v.h3,
                    onChanged: v.aktif ? (x) => _ubah((s) => s.h3 = x) : null,
                  ),
                  ToggleRow(
                    title: '1 hari sebelum',
                    sub: 'Pengingat kedua',
                    value: v.h1,
                    onChanged: v.aktif ? (x) => _ubah((s) => s.h1 = x) : null,
                  ),
                  ToggleRow(
                    title: 'Hari H',
                    sub: 'Pengingat di hari jatuh tempo',
                    value: v.h0,
                    onChanged: v.aktif ? (x) => _ubah((s) => s.h0 = x) : null,
                  ),
                  KListItem(
                    title: 'Jam pengingat',
                    subtitle: '${v.jam.toString().padLeft(2, '0')}.${v.menit.toString().padLeft(2, '0')} WIB',
                    chevron: true,
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(hour: v.jam, minute: v.menit),
                      );
                      if (t != null) {
                        await _ubah((s) {
                          s.jam = t.hour;
                          s.menit = t.minute;
                        });
                      }
                    },
                  ),
                ]),
                KCard.col([
                  const H3('Status pembayaran'),
                  ToggleRow(
                    title: 'Saat Ibu Kos mengonfirmasi atau menolak',
                    sub: 'Kabar langsung di ponsel',
                    value: v.statusBayar,
                    divider: false,
                    onChanged: (x) => _ubah((s) => s.statusBayar = x),
                  ),
                ]),
              ],
            ),
    );
  }
}

/// Bantuan: pertanyaan umum dan kontak.
class BantuanPenyewa extends StatelessWidget {
  final PenyewaData d;
  const BantuanPenyewa(this.d, {super.key});

  static const faq = [
    (
      'Bagaimana cara bayar lewat QRIS?',
      'Pilih Bayar Sekarang di Beranda, pilih Bayar digital, lalu pindai kode QR atau pakai nomor virtual account. Di proyek ini pembayaran digital masih mode simulasi.',
    ),
    (
      'Kenapa bukti transfer saya ditolak?',
      'Ibu Kos menolak bila nominal tidak sesuai, foto buram, atau rekening tujuan salah. Alasannya selalu ditulis di layar Bukti Ditolak.',
    ),
    (
      'Bagaimana cara mengajukan keringanan?',
      'Dari Beranda atau Tagihan, pilih Ajukan keringanan, isi tanggal dan alasan, lalu kirim ke Ibu Kos.',
    ),
    (
      'Apa yang terjadi kalau telat bayar?',
      'Ada masa tenggang setelah jatuh tempo. Setelah itu denda dihitung per hari sampai pembayaran dikirim.',
    ),
    (
      'Bagaimana cara pindah kamar?',
      'Buka Kos Saya, pilih Pindah kamar, tentukan kamar tujuan dan tanggal, lalu Ibu Kos meninjau pengajuan.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bantuan')),
    body: KView(
      children: [
        KCard(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            children: [
              for (final (q, a) in faq)
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [Muted(a)],
                  ),
                ),
            ],
          ),
        ),
        KCard.col([
          const H3('Masih butuh bantuan?'),
          const Muted('Untuk urusan kamar dan tagihan, chat Ibu Kos.'),
          KButton.secondary('Chat Ibu Kos', onPressed: () => buka(context, ChatPenyewa(d, sebagaiHalaman: true))),
        ]),
      ],
    ),
  );
}
