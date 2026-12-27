import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/ilustrasi.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'shell.dart';

/// Pengajuan keringanan pembayaran: pilih jenis, tanggal bayar baru, dan alasan.
class AjukanKeringanan extends StatefulWidget {
  final PenyewaData d;
  final Tagihan t;
  const AjukanKeringanan(this.d, this.t, {super.key});
  @override
  State<AjukanKeringanan> createState() => _AjukanKeringananState();
}

class _AjukanKeringananState extends State<AjukanKeringanan> {
  String jenis = 'Perpanjangan waktu bayar';
  late DateTime tanggal = () {
    final usul = widget.t.jatuhTempo.add(const Duration(days: 5));
    final besok = DateTime.now().add(const Duration(days: 1));
    return usul.isAfter(besok) ? usul : besok;
  }();
  late final tglCtrl = TextEditingController(text: tgl(tanggal));
  final alasan = TextEditingController();
  final nominal = TextEditingController();
  bool kirim = false;

  @override
  void dispose() {
    tglCtrl.dispose();
    alasan.dispose();
    nominal.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (alasan.text.trim().length < 5) {
      toast(context, 'Tulis alasan singkat untuk Ibu Kos.');
      return;
    }
    setState(() => kirim = true);
    try {
      await Repo.ajukan(widget.d.u, widget.d.kamar, JenisPengajuan.keringanan, {
        'jenisKeringanan': jenis,
        'tanggal': Timestamp.fromDate(tanggal),
        'tagihanId': widget.t.id,
        'bulan': widget.t.bulan,
        'alasan': alasan.text.trim(),
        if (jenis.startsWith('Bayar sebagian') && nominal.text.isNotEmpty) 'nominalSekarang': int.tryParse(nominal.text) ?? 0,
      });
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PengajuanTerkirim(
            judul: 'Pengajuan keringanan terkirim',
            baris: [('Jenis', jenis), ('Usulan bayar', tgl(tanggal)), ('Tagihan', namaBulan(widget.t.bulan))],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => kirim = false);
        toast(context, 'Gagal mengirim: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ajukan Keringanan')),
    body: KView(
      children: [
        Muted('Untuk tagihan ${namaBulan(widget.t.bulan)} sebesar ${rp(widget.t.total)}. Ibu Kos meninjau pengajuanmu sebelum memutuskan.'),
        const SizedBox(height: 4),
        KSection(title: 'Jenis keringanan', spacing: 10, children: [
          KChoice(
            value: 'Perpanjangan waktu bayar',
            group: jenis,
            onChanged: (v) => setState(() => jenis = v),
            title: 'Perpanjangan waktu bayar',
          ),
          KChoice(
            value: 'Bayar sebagian (cicil)',
            group: jenis,
            onChanged: (v) => setState(() => jenis = v),
            title: 'Bayar sebagian (cicil)',
          ),
          if (jenis.startsWith('Bayar sebagian'))
            KField(label: 'Nominal yang bisa dibayar sekarang (Rp)', controller: nominal, keyboard: TextInputType.number),
          KField(
            label: 'Usulan tanggal bayar',
            controller: tglCtrl,
            readOnly: true,
            suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: K.muted),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: tanggal,
                firstDate: DateTime.now(),
                lastDate: tanggal.add(const Duration(days: 45)),
              );
              if (d != null) {
                setState(() {
                  tanggal = d;
                  tglCtrl.text = tgl(d);
                });
              }
            },
          ),
          KField(label: 'Alasan', controller: alasan, maxLines: 4, hint: 'Ceritakan singkat kenapa butuh keringanan'),
          Muted('Dikirim ke Ibu Kos untuk ditinjau. Bila disetujui, denda ditangguhkan sampai ${tgl(tanggal)}.'),
          KButton.primary('Kirim ke Ibu Kos', busy: kirim, onPressed: _kirim),
        ]),
      ],
    ),
  );
}

/// Konfirmasi pengajuan terkirim.
class PengajuanTerkirim extends StatelessWidget {
  final String judul;
  final List<(String, String)> baris;
  const PengajuanTerkirim({super.key, required this.judul, required this.baris});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pengajuan'), automaticallyImplyLeading: false),
    body: KView(
      children: [
        const Center(child: Ilustrasi(Gambar.terkirim, height: 150)),
        const Text(
          'Pengajuan terkirim',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.3),
        ),
        const Muted('Ibu Kos akan meninjau pengajuanmu. Kamu mendapat kabar setelah ada keputusan.', align: TextAlign.center),
        KCard.col([
          H2(judul),
          KvRows([for (final (a, b) in baris) KvRow(a, b, eyebrow: true)]),
        ]),
        KButton.primary('Kembali ke Beranda', onPressed: () => keAwal(context)),
      ],
    ),
  );
}
