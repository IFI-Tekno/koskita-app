import 'package:intl/intl.dart';

final _rp = NumberFormat.decimalPattern('id_ID');

/// Rp 940.000
String rp(num n) => 'Rp ${_rp.format(n)}';

/// 10 Nov 2026
String tgl(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

/// 10 Nov
String tglPendek(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);

/// 6 Nov 2026, 09.41
String tglJam(DateTime d) => '${DateFormat('d MMM yyyy', 'id_ID').format(d)}, ${DateFormat('HH.mm').format(d)}';

/// 09.41
String jam(DateTime d) => DateFormat('HH.mm').format(d);

/// November 2026 dari kunci 2026-11
String namaBulan(String bulan) {
  final p = bulan.split('-');
  return DateFormat('MMMM yyyy', 'id_ID').format(DateTime(int.parse(p[0]), int.parse(p[1])));
}

/// Nov 2026 dari kunci 2026-11
String namaBulanPendek(String bulan) {
  final p = bulan.split('-');
  return DateFormat('MMM yyyy', 'id_ID').format(DateTime(int.parse(p[0]), int.parse(p[1])));
}

/// Inisial nama, misalnya Dewi Lestari -> DL
String inisial(String nama) {
  final parts = nama.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((w) => w[0].toUpperCase()).join();
}

/// Kata pertama, misalnya Dewi Lestari -> Dewi
String namaDepan(String nama) {
  final t = nama.trim();
  if (t.isEmpty) return '';
  return t.split(RegExp(r'\s+')).first;
}
