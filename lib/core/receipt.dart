import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'format.dart';
import 'models.dart';

/// Kuitansi digital dalam bentuk PDF yang bisa diunduh atau dibagikan.
class Kuitansi {
  static Future<void> bagikan({required Pembayaran p, required Tagihan? t, required String namaKos, required String namaPemilik}) async {
    final doc = pw.Document(title: 'Kuitansi ${p.noKuitansi}', author: 'KosKita');
    final hijau = PdfColor.fromInt(0xFF1F5E4A);
    final abu = PdfColor.fromInt(0xFF6E6E6E);
    pw.Widget baris(String a, String b, {bool tebal = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            a,
            style: pw.TextStyle(color: tebal ? PdfColors.black : abu, fontWeight: tebal ? pw.FontWeight.bold : null),
          ),
          pw.Text(b, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'koskita.',
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: hijau),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFE4EFE5), borderRadius: pw.BorderRadius.circular(8)),
                  child: pw.Text(
                    'LUNAS',
                    style: pw.TextStyle(color: PdfColor.fromInt(0xFF2A7038), fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('Kuitansi pembayaran kos', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            baris('No. kuitansi', p.noKuitansi),
            baris('Diterima dari', p.tenantNama),
            baris('Untuk', 'Sewa kamar ${p.kamarNomor}, air, wifi ${namaBulanPendek(p.bulan)}'),
            if (t != null) baris('Sewa / air / wifi', '${rp(t.sewa)} / ${rp(t.air)} / ${rp(t.wifi)}'),
            if (p.denda > 0) baris('Denda', rp(p.denda)),
            baris('Metode', p.namaMetode),
            baris('Tanggal', tgl(p.diputuskan ?? p.dibuat ?? DateTime.now())),
            pw.Divider(color: PdfColor.fromInt(0xFFE5E2D8)),
            baris('Total dibayar', rp(p.jumlah), tebal: true),
            pw.SizedBox(height: 16),
            pw.Text('Dikonfirmasi oleh $namaPemilik, $namaKos.', style: pw.TextStyle(color: abu, fontSize: 10)),
          ],
        ),
      ),
    );
    final bytes = await doc.save();
    await Printing.sharePdf(bytes: bytes, filename: 'kuitansi-${p.noKuitansi.replaceAll('/', '-')}.pdf');
  }
}
