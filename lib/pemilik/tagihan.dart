import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/kuitansi.dart';
import '../core/format.dart';
import '../core/logic.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../penyewa/bayar.dart' show lihatFoto;
import 'shell.dart';

enum _FBayar { cek, lunas, semua }

/// Tab Tagihan pemilik: pembayaran masuk (perlu dicek / lunas / semua) dan status tagihan bulan ini.
class PembayaranMasuk extends StatefulWidget {
  final PemilikData d;
  const PembayaranMasuk(this.d, {super.key});
  @override
  State<PembayaranMasuk> createState() => _PembayaranMasukState();
}

class _PembayaranMasukState extends State<PembayaranMasuk> {
  _FBayar f = _FBayar.cek;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final bulan = kunciBulan(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran Masuk'),
        actions: [
          IconButton(tooltip: 'Riwayat per bulan', icon: const Icon(Icons.history), onPressed: () => buka(context, RiwayatPemilik(d))),
          IconButton(tooltip: 'Atur tagihan', icon: const Icon(Icons.tune), onPressed: () => buka(context, AturTagihan(d))),
        ],
      ),
      body: Watch<List<Pembayaran>>(
        Repo.pembayaranPemilik(d.u.uid),
        id: 'bayar-pemilik/${d.u.uid}',
        builder: (context, bayar) => Watch<List<Tagihan>>(
          Repo.tagihanPemilik(d.u.uid),
          id: 'tagihan-pemilik/${d.u.uid}',
          builder: (context, tagihan) {
            final cek = bayar.where((p) => p.status == StatusBayar.menunggu).toList();
            final lunas = bayar.where((p) => p.status == StatusBayar.lunas).toList();
            final tampil = switch (f) {
              _FBayar.cek => cek,
              _FBayar.lunas => lunas,
              _FBayar.semua => bayar,
            };
            final ini = tagihan.where((t) => t.bulan == bulan).toList()..sort((a, b) => a.kamarNomor.compareTo(b.kamarNomor));
            return KView(
              children: [
                KSeg<_FBayar>(
                  options: [(_FBayar.cek, 'Perlu dicek ${cek.length}'), (_FBayar.lunas, 'Lunas ${lunas.length}'), (_FBayar.semua, 'Semua')],
                  value: f,
                  onChanged: (v) => setState(() => f = v),
                ),
                if (tampil.isEmpty)
                  EmptyState(
                    icon: Icons.check,
                    title: f == _FBayar.cek ? 'Tidak ada pembayaran menunggu' : 'Belum ada pembayaran',
                    sub: f == _FBayar.cek ? 'Semua pembayaran sudah dicek.' : 'Pembayaran dari penyewa akan tampil di sini.',
                  )
                else
                  KCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: KList([
                      for (final p in tampil)
                        KListItem(
                          leading: KAvatar(inisial(p.tenantNama)),
                          title: '${p.tenantNama} · Kamar ${p.kamarNomor}',
                          subtitle: '${p.namaMetode} · ${namaBulanPendek(p.bulan)}${p.dibuat != null ? ' · ${tglJam(p.dibuat!)}' : ''}',
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                rp(p.jumlah),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
                              ),
                              const SizedBox(height: 4),
                              badgeBayar(p),
                            ],
                          ),
                          onTap: () =>
                              buka(context, p.status == StatusBayar.lunas ? KuitansiScreen(paymentId: p.id, kos: d.kos) : CekBukti(d, p)),
                        ),
                    ]),
                  ),
                KCard.col([
                  H3('Tagihan ${namaBulan(bulan)}'),
                  if (ini.isEmpty)
                    const Muted('Belum ada tagihan bulan ini. Tagihan terbit otomatis untuk kamar yang terisi.')
                  else
                    KList([
                      for (final t in ini)
                        KListItem(
                          leading: KunciKamar(t.kamarNomor, tinggi: 28),
                          title: t.tenantNama,
                          subtitle: rp(t.lunas ? t.total + t.dendaDibayar : t.totalDenganDenda()),
                          trailing: badgeTagihan(t),
                        ),
                    ]),
                ]),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Cek bukti transfer / konfirmasi tunai (Layar 5): foto bukti, dua kotak centang pencocokan,
/// Terima aktif setelah keduanya dicentang, atau Tolak dengan alasan.
class CekBukti extends StatefulWidget {
  final PemilikData d;
  final Pembayaran awal;
  const CekBukti(this.d, this.awal, {super.key});
  @override
  State<CekBukti> createState() => _CekBuktiState();
}

class _CekBuktiState extends State<CekBukti> {
  bool cocokNominal = false;
  bool uangMasuk = false;
  bool terimaTunai = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final tunai = widget.awal.metode == 'tunai';
    return Scaffold(
      appBar: AppBar(title: Text(tunai ? 'Konfirmasi Tunai' : 'Cek Bukti Transfer')),
      body: Watch<Pembayaran?>(
        Repo.pembayaran(widget.awal.id),
        id: widget.awal.id,
        builder: (context, live) {
          final p = live ?? widget.awal;
          final selesai = p.status != StatusBayar.menunggu;
          final siap = tunai ? terimaTunai : (cocokNominal && uangMasuk);
          return KView(
            children: [
              KCard.col([
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.tenantNama, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Muted('Kamar ${p.kamarNomor} · ${p.namaMetode}'),
                        ],
                      ),
                    ),
                    badgeBayar(p),
                  ],
                ),
                if (p.dibuat != null) Muted('Dikirim ${tglJam(p.dibuat!)}'),
              ]),
              if (!tunai)
                p.foto == null
                    ? const FotoPlaceholder('Foto bukti tidak tersedia')
                    : GestureDetector(
                        onTap: () => lihatFoto(context, p.foto!),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(K.rCard),
                              child: Image.memory(p.foto!, height: 260, width: double.infinity, fit: BoxFit.cover),
                            ),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.zoom_in, color: Colors.white, size: 16),
                                    SizedBox(width: 4),
                                    Text('Ketuk untuk perbesar', style: TextStyle(color: Colors.white, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              KCard.col([
                H3('Tagihan ${namaBulan(p.bulan)}'),
                KvRows([
                  if (p.tanggalTransfer != null) KvRow('Tanggal transfer', tgl(p.tanggalTransfer!), eyebrow: true),
                  if (!tunai) KvRow('Rekening tujuan', '${d.kos.bank} ${d.kos.noRekening}', eyebrow: true),
                  if (p.denda > 0) KvRow('Termasuk denda', rp(p.denda), eyebrow: true),
                  KvRow('Total', rp(p.jumlah), total: true),
                ]),
              ]),
              if (selesai)
                KBanner(
                  p.status == StatusBayar.lunas
                      ? 'Pembayaran ini sudah ditandai lunas${p.diputuskan != null ? ' pada ${tglJam(p.diputuskan!)}' : ''}.'
                      : 'Pembayaran ini sudah ditolak. Alasan: ${p.alasan}',
                  kind: p.status == StatusBayar.lunas ? BannerKind.ok : BannerKind.bad,
                  icon: p.status == StatusBayar.lunas ? Icons.check : Icons.info_outline,
                )
              else ...[
                KCard.col([
                  H3(tunai ? 'Konfirmasi tunai' : 'Cocokkan sebelum menerima'),
                  if (tunai)
                    KCheck(
                      value: terimaTunai,
                      onChanged: (v) => setState(() => terimaTunai = v),
                      text: 'Saya sudah menerima uang tunai ${rp(p.jumlah)} dari ${p.tenantNama}.',
                    )
                  else ...[
                    KCheck(
                      value: cocokNominal,
                      onChanged: (v) => setState(() => cocokNominal = v),
                      text: 'Nominal di foto sama dengan tagihan (${rp(p.jumlah)}).',
                    ),
                    KCheck(value: uangMasuk, onChanged: (v) => setState(() => uangMasuk = v), text: 'Uang sudah masuk ke rekening.'),
                  ],
                  const Muted('Setelah dikonfirmasi, status menjadi Lunas dan kuitansi digital terkirim ke penyewa.'),
                ]),
                BtnRow([
                  KButton.primary(
                    tunai ? 'Konfirmasi diterima' : 'Terima, tandai lunas',
                    onPressed: siap
                        ? () async {
                            final ok = await jalankan(context, () => Repo.terimaPembayaran(p), pesan: 'Menandai lunas…');
                            if (ok && context.mounted) {
                              toast(context, 'Pembayaran ditandai lunas, kuitansi dikirim.');
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => KuitansiScreen(paymentId: p.id, kos: d.kos),
                                ),
                              );
                            }
                          }
                        : null,
                  ),
                  if (!siap) Muted(tunai ? 'Centang konfirmasi dulu untuk menerima.' : 'Centang kedua poin dulu untuk menerima.'),
                  KButton.secondary(tunai ? 'Belum menerima' : 'Tolak bukti', onPressed: () => buka(context, TolakBukti(p))),
                ]),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Tolak bukti dengan alasan. Penyewa bisa mengunggah ulang; tagihan tetap belum lunas.
class TolakBukti extends StatefulWidget {
  final Pembayaran p;
  const TolakBukti(this.p, {super.key});
  @override
  State<TolakBukti> createState() => _TolakBuktiState();
}

class _TolakBuktiState extends State<TolakBukti> {
  late final tunai = widget.p.metode == 'tunai';
  late final alasanList = tunai
      ? ['Belum menerima uang tunai', 'Nominal kurang', 'Lainnya']
      : ['Nominal tidak sesuai', 'Foto tidak jelas', 'Rekening tujuan salah', 'Lainnya'];
  late String pilih = alasanList.first;
  late final pesan = TextEditingController(
    text: tunai ? 'Saya belum menerima uang tunai untuk tagihan ini.' : 'Nominal pada bukti berbeda dengan tagihan ${rp(widget.p.jumlah)}.',
  );

  @override
  void dispose() {
    pesan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tunai ? 'Belum Menerima' : 'Tolak Bukti')),
    body: KView(
      children: [
        KCard.col([
          const H3('Alasan penolakan'),
          for (final a in alasanList) KChoice<String>(value: a, group: pilih, onChanged: (v) => setState(() => pilih = v), title: a),
          KField(label: 'Pesan untuk penyewa', controller: pesan, maxLines: 4),
          const Muted('Penyewa bisa mengirim ulang. Tagihan tetap berstatus belum lunas.'),
          KButton.primary(
            'Kirim penolakan',
            onPressed: () async {
              final alasan = pesan.text.trim().isEmpty ? pilih : '$pilih. ${pesan.text.trim()}';
              final ok = await jalankan(context, () => Repo.tolakPembayaran(widget.p, alasan), pesan: 'Mengirim…');
              if (ok && context.mounted) {
                toast(context, 'Penolakan terkirim, penyewa diberi tahu.');
                Navigator.of(context)
                  ..pop()
                  ..pop();
              }
            },
          ),
        ]),
      ],
    ),
  );
}

/// Atur tagihan: jatuh tempo, masa tenggang, denda, rekening, dan paket wifi.
class AturTagihan extends StatefulWidget {
  final PemilikData d;
  const AturTagihan(this.d, {super.key});
  @override
  State<AturTagihan> createState() => _AturTagihanState();
}

class _AturTagihanState extends State<AturTagihan> {
  late final k = widget.d.kos;
  late final tempo = TextEditingController(text: '${k.tanggalJatuhTempo}');
  late final tenggang = TextEditingController(text: '${k.masaTenggang}');
  late final denda = TextEditingController(text: '${k.dendaPerHari}');
  late final bank = TextEditingController(text: k.bank);
  late final rek = TextEditingController(text: k.noRekening);
  late final atasNama = TextEditingController(text: k.atasNama);
  late final wifi = [for (final p in k.paketWifi) (p.mbps, TextEditingController(text: '${p.harga}'))];
  final _angka = [FilteringTextInputFormatter.digitsOnly];

  @override
  Widget build(BuildContext context) {
    final t = int.tryParse(tempo.text) ?? 10;
    final g = int.tryParse(tenggang.text) ?? 0;
    final dd = int.tryParse(denda.text) ?? 0;
    final contohTelat = g + 2;
    return Scaffold(
      appBar: AppBar(title: const Text('Atur Tagihan')),
      body: KView(
        children: [
          KCard.col([
            const H3('Denda & masa tenggang'),
            KField(
              label: 'Jatuh tempo tiap tanggal (1-28)',
              controller: tempo,
              keyboard: TextInputType.number,
              formatters: _angka,
              onChanged: (_) => setState(() {}),
            ),
            KField(
              label: 'Masa tenggang (hari)',
              controller: tenggang,
              keyboard: TextInputType.number,
              formatters: _angka,
              onChanged: (_) => setState(() {}),
            ),
            KField(
              label: 'Denda per hari setelah masa tenggang (Rp)',
              controller: denda,
              keyboard: TextInputType.number,
              formatters: _angka,
              onChanged: (_) => setState(() {}),
            ),
            KBanner(
              'Contoh: jatuh tempo tanggal $t. Penyewa membayar $contohTelat hari setelahnya, lewat 2 hari dari masa tenggang. '
              'Denda ${rp(hitungDenda(
                jatuhTempo: DateTime(2026, 1, t.clamp(1, 28)),
                masaTenggang: g,
                dendaPerHari: dd,
                hariIni: DateTime(2026, 1, t.clamp(1, 28)).add(Duration(days: contohTelat)),
              ))}.',
              icon: Icons.info_outline,
            ),
          ]),
          KCard.col([
            const H3('Rekening tujuan transfer'),
            KField(label: 'Nama bank', controller: bank),
            KField(label: 'No. rekening', controller: rek, keyboard: TextInputType.number),
            KField(label: 'Atas nama', controller: atasNama),
          ]),
          KCard.col([
            const H3('Paket wifi'),
            for (final (mbps, c) in wifi)
              KField(label: '$mbps Mbps (Rp per bulan)', controller: c, keyboard: TextInputType.number, formatters: _angka),
            const Muted('Harga baru berlaku di tagihan bulan berikutnya. Penyewa mengajukan ganti paket lewat menu Kos Saya.'),
          ]),
          KButton.primary(
            'Simpan aturan',
            onPressed: () async {
              final ok = await jalankan(
                context,
                () => Repo.ubahKos(k.id, {
                  'tanggalJatuhTempo': t.clamp(1, 28),
                  'masaTenggang': g,
                  'dendaPerHari': dd,
                  'bank': bank.text.trim(),
                  'noRekening': rek.text.trim(),
                  'atasNama': atasNama.text.trim(),
                  'paketWifi': [for (final (mbps, c) in wifi) PaketWifi(mbps, int.tryParse(c.text) ?? 0).toMap()],
                }),
              );
              if (ok && context.mounted) {
                toast(context, 'Aturan tersimpan. Berlaku untuk tagihan bulan berikutnya.');
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Riwayat pembayaran per bulan (pemilik).
class RiwayatPemilik extends StatefulWidget {
  final PemilikData d;
  const RiwayatPemilik(this.d, {super.key});
  @override
  State<RiwayatPemilik> createState() => _RiwayatPemilikState();
}

class _RiwayatPemilikState extends State<RiwayatPemilik> {
  String? bulan;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riwayat')),
    body: Watch<List<Tagihan>>(
      Repo.tagihanPemilik(widget.d.u.uid),
      id: 'tagihan-pemilik/${widget.d.u.uid}',
      builder: (context, semua) {
        final bulanList = semua.map((t) => t.bulan).toSet().toList()..sort((a, b) => b.compareTo(a));
        if (bulanList.isEmpty) {
          return const EmptyState(
            icon: Icons.history,
            title: 'Belum ada riwayat',
            sub: 'Riwayat tagihan muncul setelah tagihan pertama terbit.',
          );
        }
        final b = bulan ?? bulanList.first;
        final list = semua.where((t) => t.bulan == b).toList()..sort((x, y) => x.kamarNomor.compareTo(y.kamarNomor));
        final lunas = list.where((t) => t.lunas).toList();
        final terkumpul = lunas.fold<int>(0, (a, t) => a + t.total + t.dendaDibayar);
        return KView(
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final m in bulanList)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(namaBulanPendek(m)),
                        selected: m == b,
                        onSelected: (_) => setState(() => bulan = m),
                        selectedColor: K.accentSoft,
                        side: const BorderSide(color: K.line),
                      ),
                    ),
                ],
              ),
            ),
            KCard.col([
              const Eyebrow('Bulan'),
              Row(
                children: [
                  Expanded(child: H2(namaBulan(b))),
                  KBadge('Lunas ${lunas.length}/${list.length}', BadgeKind.ok),
                ],
              ),
              Amount(terkumpul, small: true),
              const Muted('terkumpul'),
            ]),
            KCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: KList([
                for (final t in list)
                  KListItem(
                    leading: KunciKamar(t.kamarNomor, tinggi: 28),
                    title: t.tenantNama,
                    subtitle: [
                      if (t.dibayarPada != null) 'dibayar ${tglPendek(t.dibayarPada!)}',
                      if (t.metode != null) t.metode!,
                      if ((t.lunas ? t.dendaDibayar : t.denda()) > 0) 'denda ${rp(t.lunas ? t.dendaDibayar : t.denda())}',
                    ].join(' · '),
                    trailing: badgeTagihan(t),
                    onTap: t.lunas && t.paymentId != null
                        ? () => buka(context, KuitansiScreen(paymentId: t.paymentId!, kos: widget.d.kos, tagihan: t))
                        : null,
                  ),
              ]),
            ),
            Muted('${list.length - lunas.length} kamar belum lunas.'),
          ],
        );
      },
    ),
  );
}

/// Semua tagihan satu penyewa (dibuka dari Daftar Penyewa atau Ubah Kamar).
class TagihanPenyewaPemilik extends StatelessWidget {
  final PemilikData d;
  final Kamar k;
  const TagihanPenyewaPemilik(this.d, this.k, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(k.tenantNama)),
    body: Watch<List<Tagihan>>(
      Repo.tagihanPemilik(d.u.uid),
      id: 'tagihan-pemilik/${d.u.uid}',
      builder: (context, semua) {
        final list = semua.where((t) => t.tenantId == k.tenantId).toList();
        return KView(
          children: [
            KCard.col([
              Text('Kamar ${k.nomor} · Lantai ${k.lantai}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (k.tenantSejak != null) Muted('Menghuni sejak ${tgl(k.tenantSejak!)}'),
            ]),
            if (list.isEmpty)
              const KCard(child: Muted('Belum ada tagihan.'))
            else
              for (final t in list)
                KCard.col([
                  Row(
                    children: [
                      Expanded(child: H3(namaBulan(t.bulan))),
                      badgeTagihan(t),
                    ],
                  ),
                  Muted('Jatuh tempo ${tgl(t.jatuhTempo)}'),
                  RincianTagihan(t),
                  if (t.lunas && t.paymentId != null)
                    KButton.secondary(
                      'Lihat kuitansi',
                      onPressed: () => buka(context, KuitansiScreen(paymentId: t.paymentId!, kos: d.kos, tagihan: t)),
                    ),
                ]),
          ],
        );
      },
    ),
  );
}
