import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../common/chat.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';
import 'tagihan.dart';

enum _FKamar { semua, terisi, kosong }

/// Daftar kamar dengan filter Semua / Terisi / Kosong, dikelompokkan per lantai.
class DaftarKamar extends StatefulWidget {
  final PemilikData d;
  const DaftarKamar(this.d, {super.key});
  @override
  State<DaftarKamar> createState() => _DaftarKamarState();
}

class _DaftarKamarState extends State<DaftarKamar> {
  _FKamar f = _FKamar.semua;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Kamar'),
        actions: [
          IconButton(tooltip: 'Daftar penyewa', icon: const Icon(Icons.people_outline), onPressed: () => buka(context, DaftarPenyewa(d))),
          IconButton(tooltip: 'Tambah kamar', icon: const Icon(Icons.add), onPressed: () => buka(context, FormKamar(d))),
        ],
      ),
      body: Watch<List<Kamar>>(
        Repo.kamarKos(d.kos.id),
        id: 'kamar-kos/${d.kos.id}',
        builder: (context, semua) {
          final terisi = semua.where((k) => k.terisi).length;
          final list = semua.where((k) => f == _FKamar.semua || (f == _FKamar.terisi ? k.terisi : !k.terisi)).toList();
          final lantai = list.map((k) => k.lantai).toSet().toList()..sort();
          return KView(
            children: [
              KSeg<_FKamar>(
                options: [
                  (_FKamar.semua, 'Semua ${semua.length}'),
                  (_FKamar.terisi, 'Terisi $terisi'),
                  (_FKamar.kosong, 'Kosong ${semua.length - terisi}'),
                ],
                value: f,
                onChanged: (v) => setState(() => f = v),
              ),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.key_outlined,
                  title: semua.isEmpty ? 'Belum ada kamar' : 'Tidak ada kamar di filter ini',
                  sub: semua.isEmpty ? 'Tambahkan kamar lewat tombol + di atas.' : 'Coba pilih Semua.',
                ),
              for (final l in lantai)
                KSection(title: 'Lantai $l', spacing: 0, children: [
                  KCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: KList([
                    for (final k in list.where((k) => k.lantai == l))
                      KListItem(
                        leading: KunciKamar(k.nomor, tinggi: 28),
                        title: k.terisi ? k.tenantNama : 'Kosong',
                        subtitle: k.terisi ? 'Terisi' : 'Kode gabung ${k.kode}',
                        trailing: Text(
                          rp(k.sewa),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                        onTap: () => buka(context, FormKamar(d, kamar: k)),
                      ),
                    ]),
                  ),
                ]),
            ],
          );
        },
      ),
    );
  }
}

/// Tambah atau ubah kamar: tarif, paket wifi, fasilitas, kode gabung.
class FormKamar extends StatefulWidget {
  final PemilikData d;
  final Kamar? kamar;
  const FormKamar(this.d, {super.key, this.kamar});
  @override
  State<FormKamar> createState() => _FormKamarState();
}

class _FormKamarState extends State<FormKamar> {
  late final k = widget.kamar;
  late final nomor = TextEditingController(text: k?.nomor ?? '');
  late final lantai = TextEditingController(text: '${k?.lantai ?? 1}');
  late final sewa = TextEditingController(text: '${k?.sewa ?? 800000}');
  late final air = TextEditingController(text: '${k?.air ?? 40000}');
  late final fasilitas = TextEditingController(text: k?.fasilitas ?? '');
  late int wifi = k?.wifiMbps ?? 10;
  final _angka = [FilteringTextInputFormatter.digitsOnly];

  Map<String, dynamic> get _data => {
    'nomor': nomor.text.trim().padLeft(2, '0'),
    'lantai': int.tryParse(lantai.text) ?? 1,
    'sewa': int.tryParse(sewa.text) ?? 0,
    'air': int.tryParse(air.text) ?? 0,
    'wifiMbps': wifi,
    'wifiHarga': widget.d.kos.hargaWifi(wifi),
    'fasilitas': fasilitas.text.trim(),
  };

  Future<void> _simpan() async {
    if (nomor.text.trim().isEmpty) {
      toast(context, 'Isi nomor kamar.');
      return;
    }
    final ok = await jalankan(context, () async {
      if (k == null) {
        await Repo.tambahKamar(widget.d.kos.id, _data);
      } else {
        await Repo.ubahKamar(k!.id, _data);
      }
    });
    if (ok && mounted) {
      toast(context, k == null ? 'Kamar ditambahkan.' : 'Kamar tersimpan. Tarif baru berlaku di tagihan berikutnya.');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final kamar = k;
    return Scaffold(
      appBar: AppBar(title: Text(kamar == null ? 'Tambah Kamar' : 'Ubah Kamar ${kamar.nomor}')),
      body: KView(
        children: [
          KCard.col([
            KField(label: 'Nomor kamar', controller: nomor, keyboard: TextInputType.number, formatters: _angka, readOnly: kamar != null),
            KField(label: 'Lantai', controller: lantai, keyboard: TextInputType.number, formatters: _angka),
            KField(label: 'Harga sewa per bulan', controller: sewa, keyboard: TextInputType.number, formatters: _angka),
            KField(label: 'Air per bulan', controller: air, keyboard: TextInputType.number, formatters: _angka),
            const Text('Paket wifi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            DropdownButtonFormField<int>(
              initialValue: d.kos.paketWifi.any((p) => p.mbps == wifi) ? wifi : d.kos.paketWifi.first.mbps,
              isExpanded: true,
              style: const TextStyle(fontFamily: K.font, fontSize: 15, color: K.ink),
              items: [
                for (final p in d.kos.paketWifi)
                  DropdownMenuItem(
                    value: p.mbps,
                    child: Text('${p.mbps} Mbps · ${rp(p.harga)}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => wifi = v ?? wifi),
            ),
            KField(label: 'Fasilitas kamar', controller: fasilitas, hint: 'Kasur, Lemari, Kamar mandi dalam'),
            KButton.primary(kamar == null ? 'Tambah kamar' : 'Simpan perubahan', onPressed: _simpan),
          ]),
          if (kamar != null) ...[
            Watch<Kamar?>(
              Repo.kamar(kamar.id),
              id: 'kamar/${kamar.id}',
              builder: (context, live) {
                final km = live ?? kamar;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: gap([
                    KCard.col([
                      const Eyebrow('Kode gabung'),
                      Row(
                        children: [
                          Expanded(
                            child: Text(km.kode, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 2)),
                          ),
                          IconButton(
                            tooltip: 'Salin kode',
                            icon: const Icon(Icons.copy_rounded, color: K.secondary),
                            onPressed: () => salin(context, km.kode),
                          ),
                          IconButton(
                            tooltip: 'Bagikan lewat WhatsApp',
                            icon: const Icon(Icons.share_outlined, color: K.secondary),
                            onPressed: () => launchUrl(
                              Uri.parse(
                                'https://wa.me/?text=${Uri.encodeComponent('Kode gabung ${d.kos.nama} Kamar ${km.nomor} di KosKita: ${km.kode}')}',
                              ),
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                        ],
                      ),
                      KButton.secondary(
                        'Buat kode baru',
                        icon: Icons.refresh,
                        onPressed: () async {
                          final ya = await konfirmasi(
                            context,
                            judul: 'Buat kode baru?',
                            isi: 'Kode lama ${km.kode} tidak bisa dipakai lagi.',
                            ya: 'Buat kode baru',
                          );
                          if (ya && context.mounted) await jalankan(context, () => Repo.gantiKode(km), pesan: 'Membuat kode…');
                        },
                      ),
                    ]),
                    if (km.terisi)
                      KCard.col([
                        const Eyebrow('Penyewa'),
                        Row(
                          children: [
                            KAvatar(inisial(km.tenantNama)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(km.tenantNama, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  if (km.tenantSejak != null) Muted('Menghuni sejak ${tgl(km.tenantSejak!)}'),
                                ],
                              ),
                            ),
                          ],
                        ),
                        BtnRow([
                          KButton.secondary('Lihat tagihan penyewa', onPressed: () => buka(context, TagihanPenyewaPemilik(d, km))),
                          KButton.secondary(
                            'Chat ${namaDepan(km.tenantNama)}',
                            onPressed: () => buka(
                              context,
                              ChatPemilikRoom(
                                kos: d.kos,
                                thread: ChatThread(
                                  id: Repo.idChat(d.kos.id, km.tenantId!),
                                  kosId: d.kos.id,
                                  ownerId: d.kos.ownerId,
                                  tenantId: km.tenantId!,
                                  tenantNama: km.tenantNama,
                                  kamarNomor: km.nomor,
                                  terakhir: '',
                                ),
                              ),
                            ),
                          ),
                        ]),
                      ])
                    else
                      KButton.danger(
                        'Hapus kamar',
                        icon: Icons.delete_outline,
                        onPressed: () async {
                          final ya = await konfirmasi(
                            context,
                            judul: 'Hapus Kamar ${km.nomor}?',
                            isi: 'Kamar dan kode gabungnya dihapus. Tidak bisa dibatalkan.',
                            ya: 'Hapus',
                            bahaya: true,
                          );
                          if (!ya || !context.mounted) return;
                          final ok = await jalankan(context, () => Repo.hapusKamar(km), pesan: 'Menghapus…');
                          if (ok && context.mounted) Navigator.pop(context);
                        },
                      ),
                  ], 12),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Daftar penyewa dengan status tagihan dan pencarian.
class DaftarPenyewa extends StatefulWidget {
  final PemilikData d;
  const DaftarPenyewa(this.d, {super.key});
  @override
  State<DaftarPenyewa> createState() => _DaftarPenyewaState();
}

class _DaftarPenyewaState extends State<DaftarPenyewa> {
  String cari = '';

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Penyewa')),
      body: Watch<List<Kamar>>(
        Repo.kamarKos(d.kos.id),
        id: 'kamar-kos/${d.kos.id}',
        builder: (context, kamar) => Watch<List<Tagihan>>(
          Repo.tagihanPemilik(d.u.uid),
          id: 'tagihan-pemilik/${d.u.uid}',
          builder: (context, tagihan) {
            final q = cari.toLowerCase();
            final terisi = kamar.where((k) => k.terisi && '${k.tenantNama} kamar ${k.nomor}'.toLowerCase().contains(q)).toList();
            return KView(
              children: [
                TextField(
                  onChanged: (v) => setState(() => cari = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau kamar',
                    prefixIcon: Icon(Icons.search, color: K.muted),
                  ),
                ),
                if (terisi.isEmpty)
                  const EmptyState(
                    icon: Icons.people_outline,
                    title: 'Belum ada penyewa',
                    sub: 'Penyewa muncul setelah memasukkan kode gabung.',
                  )
                else
                  KCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: KList([
                      for (final k in terisi)
                        _item(context, k, tagihan.where((t) => t.kamarId == k.id && t.tenantId == k.tenantId).toList()),
                    ]),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  KListItem _item(BuildContext context, Kamar k, List<Tagihan> milik) {
    final nunggak = milik.where((t) => t.menunggak()).toList();
    final terbaru = milik.isEmpty ? null : milik.first;
    final KBadge badge;
    final String ket;
    if (nunggak.isNotEmpty) {
      badge = const KBadge('Menunggak', BadgeKind.bad);
      ket = 'Tagihan ${nunggak.map((t) => namaBulanPendek(t.bulan)).join(', ')}';
    } else if (terbaru == null) {
      badge = const KBadge('Belum ada tagihan', BadgeKind.neutral);
      ket = 'Tagihan terbit otomatis tiap bulan';
    } else {
      badge = badgeTagihan(terbaru);
      ket = 'Tagihan ${namaBulanPendek(terbaru.bulan)}';
    }
    return KListItem(
      leading: KAvatar(inisial(k.tenantNama)),
      title: k.tenantNama,
      subtitle: 'Kamar ${k.nomor} · $ket',
      trailing: badge,
      onTap: () => buka(context, TagihanPenyewaPemilik(widget.d, k)),
    );
  }
}
