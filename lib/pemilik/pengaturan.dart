import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/logic.dart';
import '../core/photo.dart';
import '../core/repo.dart';
import '../core/session.dart';
import '../core/widgets.dart';
import 'shell.dart';
import 'tagihan.dart';

/// Pengaturan pemilik (ikon roda gigi di Beranda).
class PengaturanPemilik extends StatelessWidget {
  final PemilikData d;
  const PengaturanPemilik(this.d, {super.key});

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
                      Muted('Pemilik ${d.kos.nama} · ${tampilWa(u.wa)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          KCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: KList([
              KListItem(
                title: 'Profil dan data kos',
                subtitle: 'Nama, foto, nama kos, alamat',
                chevron: true,
                onTap: () => buka(context, ProfilPemilik(d)),
              ),
              KListItem(
                title: 'Atur tagihan & rekening',
                subtitle: 'Jatuh tempo, denda, paket wifi, rekening',
                chevron: true,
                onTap: () => buka(context, AturTagihan(d)),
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
                isi: 'Kamu harus masuk lagi untuk melihat pembayaran.',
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

class ProfilPemilik extends StatefulWidget {
  final PemilikData d;
  const ProfilPemilik(this.d, {super.key});
  @override
  State<ProfilPemilik> createState() => _ProfilPemilikState();
}

class _ProfilPemilikState extends State<ProfilPemilik> {
  late final nama = TextEditingController(text: widget.d.kos.namaPemilik);
  late final kos = TextEditingController(text: widget.d.kos.nama);
  late final alamat = TextEditingController(text: widget.d.kos.alamat);
  late final fasilitas = TextEditingController(text: widget.d.kos.fasilitasBersama);

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().profile ?? widget.d.u;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Data Kos')),
      body: KView(
        children: [
          KCard.col(align: CrossAxisAlignment.center, [
            Center(child: KAvatar(inisial(u.nama), size: 72, foto: u.foto)),
            KButton.secondary(
              'Ganti foto',
              icon: Icons.photo_camera_outlined,
              onPressed: () async {
                final f = await PhotoPicker.pilih(context, judul: 'Ganti foto profil');
                if (f != null && context.mounted) await jalankan(context, () => Repo.ubahProfil(foto: f), pesan: 'Menyimpan foto…');
              },
            ),
          ]),
          KCard.col([
            KField(label: 'Nama pemilik', controller: nama),
            KField(label: 'Nama kos', controller: kos),
            KField(label: 'Alamat', controller: alamat),
            KField(label: 'Fasilitas bersama', controller: fasilitas),
            KButton.primary(
              'Simpan perubahan',
              onPressed: () async {
                final ok = await jalankan(context, () async {
                  await Repo.ubahProfil(nama: nama.text.trim());
                  await Repo.ubahKos(widget.d.kos.id, {
                    'namaPemilik': nama.text.trim(),
                    'nama': kos.text.trim(),
                    'alamat': alamat.text.trim(),
                    'fasilitasBersama': fasilitas.text.trim(),
                  });
                });
                if (ok && context.mounted) {
                  toast(context, 'Profil kos tersimpan.');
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
