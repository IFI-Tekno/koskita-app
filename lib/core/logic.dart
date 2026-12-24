// Logika murni (tanpa Flutter/Firebase) supaya mudah diuji dengan unit test.
import 'dart:math';

/// Huruf dan angka untuk kode gabung. Tanpa 0/O, 1/I/L supaya tidak tertukar saat dibaca.
const String kodeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/// Kode gabung enam karakter, unik per kamar.
String buatKodeGabung([Random? rng]) {
  final r = rng ?? Random.secure();
  return List.generate(6, (_) => kodeAlphabet[r.nextInt(kodeAlphabet.length)]).join();
}

/// Rapikan kode yang diketik penyewa: huruf besar, buang spasi dan tanda.
String rapikanKode(String input) => input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Nomor WhatsApp dinormalkan ke format 62xxxxxxxxxx.
/// 0812-3456-7890, +62 812 3456 7890, dan 6281234567890 menjadi sama.
String normalisasiWa(String input) {
  var d = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) d = '62${d.substring(1)}';
  if (d.startsWith('8')) d = '62$d';
  return d;
}

/// Nomor WA valid: 62 + 9 sampai 13 digit.
bool waValid(String input) {
  final d = normalisasiWa(input);
  return d.startsWith('62') && d.length >= 11 && d.length <= 15;
}

/// Firebase Authentication memakai email. Nomor WA diubah menjadi email internal.
String emailDariWa(String wa) => '${normalisasiWa(wa)}@koskita.app';

/// Tampilkan nomor 62812... sebagai 0812 3456 7890.
String tampilWa(String wa62) {
  var d = wa62.startsWith('62') ? '0${wa62.substring(2)}' : wa62;
  final parts = <String>[];
  for (var i = 0; i < d.length; i += 4) {
    parts.add(d.substring(i, min(i + 4, d.length)));
  }
  return parts.join(' ');
}

/// Kunci bulan, misalnya 2026-11.
String kunciBulan(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

/// ID tagihan tetap per kamar per bulan (contoh: kamar07_2026-11) supaya tidak ada tagihan ganda.
String idTagihan(String kamarId, String bulan) => '${kamarId}_$bulan';

/// Tanggal jatuh tempo untuk bulan tertentu. Tanggal dibatasi 1 sampai 28 supaya ada di semua bulan.
DateTime jatuhTempo(String bulan, int tanggal) {
  final p = bulan.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), tanggal.clamp(1, 28));
}

DateTime _tanggalSaja(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jumlah hari terlambat dari jatuh tempo sampai [hariIni] (0 kalau belum lewat).
int hariTerlambat(DateTime jatuhTempo, DateTime hariIni) {
  final diff = _tanggalSaja(hariIni).difference(_tanggalSaja(jatuhTempo)).inDays;
  return diff > 0 ? diff : 0;
}

/// Denda tidak disimpan, tetapi dihitung saat tagihan dibaca:
/// denda = maks(0, hari terlambat - masa tenggang) x denda per hari.
/// Kalau keringanan disetujui, denda baru dihitung setelah [ditangguhkanSampai] tanpa masa tenggang.
int hitungDenda({
  required DateTime jatuhTempo,
  required int masaTenggang,
  required int dendaPerHari,
  required DateTime hariIni,
  DateTime? ditangguhkanSampai,
}) {
  if (ditangguhkanSampai != null) {
    return hariTerlambat(ditangguhkanSampai, hariIni) * dendaPerHari;
  }
  final telat = hariTerlambat(jatuhTempo, hariIni) - masaTenggang;
  return telat > 0 ? telat * dendaPerHari : 0;
}

/// Sisa hari menuju jatuh tempo (negatif kalau sudah lewat).
int sisaHari(DateTime jatuhTempo, DateTime hariIni) => _tanggalSaja(jatuhTempo).difference(_tanggalSaja(hariIni)).inDays;

/// Nomor kuitansi, contoh KSK/2611/0007 untuk kamar 07 bulan November 2026.
String nomorKuitansi(String bulan, String nomorKamar) {
  final p = bulan.split('-');
  final kamar = nomorKamar.replaceAll(RegExp(r'[^0-9]'), '');
  return 'KSK/${p[0].substring(2)}${p[1]}/${kamar.padLeft(4, '0')}';
}

/// Nomor kamar dari rentang, misalnya 1 sampai 6 menjadi 01..06.
List<String> nomorKamarRentang(int dari, int sampai) {
  if (sampai < dari) return [];
  return [for (var i = dari; i <= sampai; i++) i.toString().padLeft(2, '0')];
}

/// Batas ukuran foto bukti. Dokumen Firestore maksimal 1 MiB, sisakan ruang untuk data lain.
const int batasFotoByte = 900 * 1024;
