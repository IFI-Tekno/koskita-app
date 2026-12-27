import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../common/chat.dart';
import '../common/kuitansi.dart';
import '../core/format.dart';
import '../core/ilustrasi.dart';
import '../core/models.dart';
import '../core/photo.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';

/// Pilih metode bayar: digital (simulasi), unggah bukti transfer, atau tunai.
class MetodeBayar extends StatefulWidget {
  final PenyewaData d;
  final Tagihan t;
  const MetodeBayar(this.d, this.t, {super.key});
  @override
  State<MetodeBayar> createState() => _MetodeBayarState();
}

class _MetodeBayarState extends State<MetodeBayar> {
  String metode = 'transfer';

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return Scaffold(
      appBar: AppBar(title: const Text('Metode Bayar')),
      body: KView(
        children: [
          KCard.col(tint: true, [
            const Eyebrow('Total yang dibayar'),
            Amount(t.totalDenganDenda()),
            Muted('Tagihan ${namaBulan(t.bulan)} · jatuh tempo ${tgl(t.jatuhTempo)}'),
            if (t.denda() > 0) Muted('Termasuk denda ${rp(t.denda())}.'),
          ]),
          const SizedBox(height: 4),
          KSection(title: 'Pilih metode', spacing: 10, children: [
            KChoice(
              value: 'digital',
              gambar: const Ilustrasi(Gambar.metodeDigital, height: 44),
              group: metode,
              onChanged: (v) => setState(() => metode = v),
              title: 'Bayar digital',
              subtitle: 'QRIS atau virtual account (mode simulasi)',
            ),
            KChoice(
              value: 'transfer',
              gambar: const Ilustrasi(Gambar.metodeTransfer, height: 44),
              group: metode,
              onChanged: (v) => setState(() => metode = v),
              title: 'Unggah bukti transfer',
              subtitle: 'Transfer sendiri, foto buktinya',
            ),
            KChoice(
              value: 'tunai',
              gambar: const Ilustrasi(Gambar.metodeTunai, height: 44),
              group: metode,
              onChanged: (v) => setState(() => metode = v),
              title: 'Bayar tunai',
              subtitle: 'Bayar langsung ke Ibu Kos',
            ),
            KButton.primary(
              'Lanjutkan',
              onPressed: () {
                final d = widget.d;
                final page = switch (metode) {
                  'digital' => BayarDigital(d, t),
                  'tunai' => BayarTunai(d, t),
                  _ => UnggahBukti(d, t),
                };
                buka(context, page);
              },
            ),
          ]),
        ],
      ),
    );
  }
}

/// Bayar digital QRIS / virtual account dalam mode simulasi (tidak ada transaksi uang sungguhan).
class BayarDigital extends StatefulWidget {
  final PenyewaData d;
  final Tagihan t;
  const BayarDigital(this.d, this.t, {super.key});
  @override
  State<BayarDigital> createState() => _BayarDigitalState();
}

class _BayarDigitalState extends State<BayarDigital> {
  bool cek = false;

  String get va => '8808${widget.d.u.wa.replaceFirst('62', '')}'.padRight(14, '0').substring(0, 14);

  Future<void> _cekStatus() async {
    setState(() => cek = true);
    // Simulasi: setelah 900 ms pembayaran dianggap masuk (seperti prototype).
    await Future<void>.delayed(const Duration(milliseconds: 900));
    try {
      final p = await Repo.bayarDigitalSimulasi(widget.t);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => LunasScreen(widget.d, p)));
    } catch (e) {
      if (mounted) {
        setState(() => cek = false);
        toast(context, 'Gagal mencatat pembayaran: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bayar Digital')),
    body: KView(
      children: [
        KCard.col(tint: true, [const Eyebrow('Total pembayaran'), Amount(widget.t.totalDenganDenda())]),
        KCard.col(align: CrossAxisAlignment.center, [
          Center(
            // Gambar QR contoh (mode simulasi), hitam seperti QR sungguhan, tanpa bingkai tambahan di dalam kartu.
            child: const Icon(Icons.qr_code_2, size: 168, color: K.ink, semanticLabel: 'Kode QR simulasi'),
          ),
          const Center(child: H3('Kode QR simulasi')),
          const Muted('Pindai dengan aplikasi bank atau e-wallet. Berlaku sampai 23.59 hari ini.', align: TextAlign.center),
          const Center(child: Muted('Nomor virtual account')),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: K.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    va.replaceAllMapped(RegExp(r'.{4}'), (m) => '${m[0]} ').trim(),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                  ),
                ),
                IconButton(
                  tooltip: 'Salin nomor virtual account',
                  icon: const Icon(Icons.copy_rounded, color: K.secondary),
                  onPressed: () => salin(context, va),
                ),
              ],
            ),
          ),
        ]),
        const KBanner('Mode simulasi: tidak ada uang sungguhan. Tekan Cek status untuk mensimulasikan pembayaran masuk.'),
        BtnRow([
          KButton.primary(cek ? 'Menunggu pembayaran masuk' : 'Cek status pembayaran', busy: cek, onPressed: _cekStatus),
          KButton.secondary('Ganti metode bayar', onPressed: () => Navigator.pop(context)),
        ]),
      ],
    ),
  );
}

/// Unggah bukti transfer dengan kamera (Layar 3 dan Tabel 2.4).
class UnggahBukti extends StatefulWidget {
  final PenyewaData d;
  final Tagihan t;
  const UnggahBukti(this.d, this.t, {super.key});
  @override
  State<UnggahBukti> createState() => _UnggahBuktiState();
}

class _UnggahBuktiState extends State<UnggahBukti> {
  Uint8List? foto;
  DateTime tanggal = DateTime.now();
  late final tglCtrl = TextEditingController(text: tgl(tanggal));
  bool kirim = false;

  @override
  void dispose() {
    tglCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final f = await PhotoPicker.pilih(context);
    if (f != null) setState(() => foto = f);
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (d != null) {
      setState(() {
        tanggal = d;
        tglCtrl.text = tgl(d);
      });
    }
  }

  Future<void> _kirim() async {
    setState(() => kirim = true);
    try {
      await Repo.kirimPembayaran(widget.t, metode: 'transfer', foto: foto, tanggalTransfer: tanggal);
      if (!mounted) return;
      await lembarBerhasil(
        context,
        gambar: Gambar.terkirim,
        judul: 'Bukti transfer terkirim',
        isi: 'Ibu Kos akan mengecek bukti ini. Status tagihan berubah jadi Lunas setelah dikonfirmasi.',
        tombol: 'Kembali ke Beranda',
      );
      if (mounted) keAwal(context);
    } catch (e) {
      if (mounted) {
        setState(() => kirim = false);
        toast(context, 'Gagal mengirim bukti: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.d.kos;
    return Scaffold(
      appBar: AppBar(title: const Text('Unggah Bukti')),
      body: KView(
        children: [
          KCard.col([
            const H3('Transfer ke rekening'),
            KvRows([
              KvRow('Bank', k.bank, eyebrow: true),
              KvRow('No. rekening', k.noRekening, eyebrow: true),
              KvRow('Atas nama', k.atasNama, eyebrow: true),
              KvRow('Nominal', rp(widget.t.totalDenganDenda()), eyebrow: true),
            ]),
            KButton.secondary('Salin nomor rekening', icon: Icons.copy_rounded, onPressed: () => salin(context, k.noRekening)),
          ]),
          const SizedBox(height: 4),
          KSection(title: 'Foto bukti transfer', spacing: 10, children: [
            if (foto == null)
              InkWell(
                onTap: _pilihFoto,
                borderRadius: BorderRadius.circular(K.rControl),
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(K.rControl),
                    border: Border.all(color: K.inputLine),
                    color: K.bg,
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, color: K.accent, size: 28),
                      SizedBox(height: 8),
                      Text(
                        'Pilih foto bukti transfer',
                        style: TextStyle(fontWeight: FontWeight.w600, color: K.accent),
                      ),
                      SizedBox(height: 2),
                      Text('JPG atau PNG, maksimal 900 KB setelah diperkecil', style: TextStyle(fontSize: 12, color: K.muted)),
                    ],
                  ),
                ),
              )
            else ...[
              GestureDetector(
                onTap: () => lihatFoto(context, foto!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(K.rControl),
                  child: Image.memory(foto!, height: 220, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
              Row(
                children: [
                  Expanded(child: Muted('Foto siap dikirim · ${(foto!.length / 1024).round()} KB')),
                  KButton.quiet('Ganti foto', onPressed: _pilihFoto),
                ],
              ),
            ],
            KField(
              label: 'Tanggal transfer',
              controller: tglCtrl,
              readOnly: true,
              onTap: _pilihTanggal,
              suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: K.muted),
            ),
            KButton.primary('Kirim bukti', busy: kirim, onPressed: foto == null ? null : _kirim),
            if (foto == null) const Muted('Tombol Kirim bukti aktif setelah foto dipilih.'),
          ]),
        ],
      ),
    );
  }
}

/// Bayar tunai: catat bahwa uang sudah diserahkan, lalu menunggu konfirmasi pemilik.
class BayarTunai extends StatefulWidget {
  final PenyewaData d;
  final Tagihan t;
  const BayarTunai(this.d, this.t, {super.key});
  @override
  State<BayarTunai> createState() => _BayarTunaiState();
}

class _BayarTunaiState extends State<BayarTunai> {
  bool kirim = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return Scaffold(
      appBar: AppBar(title: const Text('Bayar Tunai')),
      body: KView(
        children: [
          KCard.col([
            const H3('Cara bayar tunai'),
            KvRows([
              Text('1. Siapkan uang pas ${rp(t.totalDenganDenda())}.'),
              Text('2. Serahkan langsung ke ${widget.d.kos.namaPemilik}.'),
              const Text('3. Ibu Kos mengonfirmasi di aplikasi, lalu kuitansi digital terbit.'),
            ]),
          ]),
          KButton.primary(
            'Saya sudah menyerahkan uang',
            busy: kirim,
            onPressed: () async {
              setState(() => kirim = true);
              try {
                await Repo.kirimPembayaran(t, metode: 'tunai');
                if (!context.mounted) return;
                await lembarBerhasil(
                  context,
                  gambar: Gambar.terkirim,
                  judul: 'Pembayaran tunai dicatat',
                  isi: 'Ibu Kos akan mengonfirmasi setelah menerima uangnya. Kuitansi muncul di Riwayat setelah lunas.',
                  tombol: 'Kembali ke Beranda',
                );
                if (context.mounted) keAwal(context);
              } catch (e) {
                if (context.mounted) {
                  setState(() => kirim = false);
                  toast(context, 'Gagal: $e');
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Bukti ditolak: tampilkan alasan dari pemilik, unggah ulang, atau tanya lewat chat.
class BuktiDitolak extends StatelessWidget {
  final PenyewaData d;
  final Tagihan t;
  const BuktiDitolak(this.d, this.t, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bukti Ditolak')),
    body: t.paymentId == null
        ? const Memuat()
        : Watch<Pembayaran?>(
            Repo.pembayaran(t.paymentId!),
            id: t.paymentId!,
            builder: (context, p) => KView(
              children: [
                const KBanner(
                  'Ibu Kos belum bisa menerima buktimu. Perbaiki lalu kirim ulang.',
                  kind: BannerKind.bad,
                  icon: Icons.info_outline,
                ),
                KCard.col([
                  const Eyebrow('Alasan dari Ibu Kos'),
                  Text(p?.alasan.isNotEmpty == true ? p!.alasan : 'Tidak ada alasan tertulis.'),
                ]),
                if (p != null)
                  KCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.namaMetode, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Muted('Dikirim ${p.dibuat != null ? tglJam(p.dibuat!) : '-'}'),
                            ],
                          ),
                        ),
                        const KBadge('Ditolak', BadgeKind.bad),
                      ],
                    ),
                  ),
                BtnRow([
                  KButton.primary(
                    p?.metode == 'tunai' ? 'Bayar ulang' : 'Unggah ulang bukti',
                    onPressed: () => buka(context, p?.metode == 'tunai' ? MetodeBayar(d, t) : UnggahBukti(d, t)),
                  ),
                  KButton.secondary('Tanya Ibu Kos', onPressed: () => buka(context, ChatPenyewa(d, sebagaiHalaman: true))),
                ]),
              ],
            ),
          ),
  );
}

/// Pembayaran digital (simulasi) berhasil.
class LunasScreen extends StatelessWidget {
  final PenyewaData d;
  final Pembayaran p;
  const LunasScreen(this.d, this.p, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lunas')),
    body: KView(
      children: [
        const Center(child: Ilustrasi(Gambar.sukses, height: 170)),
        Column(
          children: [
            Text(
              'Hore, ${namaBulan(p.bulan)} lunas!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.3),
            ),
            const SizedBox(height: 6),
            const Muted('Ibu Kos sudah mengonfirmasi pembayaranmu. Kuitansi digital tersimpan di Riwayat.', align: TextAlign.center),
          ],
        ),
        KCard(
          child: KvRows([
            KvRow('Metode', p.namaMetode, eyebrow: true),
            KvRow('Waktu', tglJam(p.diputuskan ?? DateTime.now()), eyebrow: true),
            KvRow('No. referensi', p.noKuitansi, eyebrow: true),
            KvRow('Total', rp(p.jumlah), eyebrow: true),
          ]),
        ),
        BtnRow([
          KButton.primary(
            'Lihat kuitansi',
            onPressed: () => buka(context, KuitansiScreen(paymentId: p.id, kos: d.kos)),
          ),
          KButton.secondary('Kembali ke Beranda', onPressed: () => keAwal(context)),
        ]),
      ],
    ),
  );
}

/// Foto bukti layar penuh yang bisa diperbesar.
void lihatFoto(BuildContext context, Uint8List foto) => Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('Foto bukti')),
      body: InteractiveViewer(maxScale: 5, child: Center(child: Image.memory(foto))),
    ),
  ),
);
