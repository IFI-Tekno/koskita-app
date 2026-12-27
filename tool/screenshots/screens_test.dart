// Render beberapa layar dengan data contoh menjadi PNG (untuk cek tampilan / bahan laporan).
// Jalankan: flutter test tool/screenshots/screens_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:koskita/auth/auth_screen.dart';
import 'package:koskita/common/tabs.dart';
import 'package:koskita/core/models.dart';
import 'package:koskita/core/theme.dart';
import 'package:koskita/pemilik/setup.dart';
import 'package:koskita/penyewa/bayar.dart';
import 'package:koskita/penyewa/beranda.dart';
import 'package:koskita/penyewa/gabung.dart';
import 'package:koskita/penyewa/pengajuan.dart';
import 'package:koskita/penyewa/shell.dart';

final kos = Kos(
  id: 'kos1', ownerId: 'o1', nama: 'Kos Melati', alamat: 'Jl. Contoh No. 12, Condongcatur', namaPemilik: 'Ibu Sari',
  tanggalJatuhTempo: 10, masaTenggang: 3, dendaPerHari: 10000, bank: 'Bank Contoh', noRekening: '1234567890',
  atasNama: 'Sari Wulandari', paketWifi: paketWifiBawaan, fasilitasBersama: 'Dapur bersama, Parkir motor, Jemuran',
);
final kamar = Kamar(
  id: 'kamar07', kosId: 'kos1', ownerId: 'o1', nomor: '07', lantai: 2, sewa: 850000, air: 40000, wifiMbps: 10,
  wifiHarga: 50000, fasilitas: 'Kasur, Lemari, Kamar mandi dalam', kode: 'K7M4QZ', tenantId: 'u1', tenantNama: 'Dewi Lestari',
);
final user = UserProfile(uid: 'u1', nama: 'Dewi Lestari', wa: '6281234567890', peran: Peran.penyewa, kosId: 'kos1', kamarId: 'kamar07');
final now = DateTime.now();
final bulan = '${now.year}-${now.month.toString().padLeft(2, '0')}';
Tagihan tagihan(StatusTagihan s, {int hariLagi = 5}) => Tagihan(
      id: 'kamar07_$bulan', kosId: 'kos1', kamarId: 'kamar07', kamarNomor: '07', ownerId: 'o1', tenantId: 'u1',
      tenantNama: 'Dewi Lestari', bulan: bulan, sewa: 850000, air: 40000, wifi: 50000, wifiMbps: 10,
      jatuhTempo: DateTime(now.year, now.month, now.day).add(Duration(days: hariLagi)), masaTenggang: 3, dendaPerHari: 10000, status: s,
    );

Future<void> _fonts() async {
  final pjs = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    pjs.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await pjs.load();
  final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<void> shot(WidgetTester tester, String name, Widget page, {Future<void> Function()? sebelum}) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: page));
  await tester.pump(const Duration(milliseconds: 400));
  if (sebelum != null) await sebelum();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
}

Widget shell(Widget body, int tab) => Scaffold(
      body: body,
      bottomNavigationBar: KTabBar(index: tab, onTap: (_) {}, items: const [
        (Icons.home_outlined, 'Beranda'),
        (Icons.receipt_long_outlined, 'Tagihan'),
        (Icons.schedule, 'Riwayat'),
        (Icons.chat_bubble_outline, 'Chat'),
        (Icons.key_outlined, 'Kos Saya'),
      ]),
    );

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await _fonts();
  });
  final d = PenyewaData(user, kamar, kos);

  testWidgets('01 masuk', (t) => shot(t, '01-masuk', const AuthScreen()));
  testWidgets('02 daftar', (t) => shot(t, '02-daftar', const AuthScreen(), sebelum: () async {
        await t.tap(find.text('Daftar').first);
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.text('Penyewa'));
        await t.pump(const Duration(milliseconds: 300));
      }));
  testWidgets('03 kode gabung', (t) => shot(t, '03-kode-gabung', const GabungKode(), sebelum: () async {
        await t.enterText(find.byType(TextField), 'K7M4QZ');
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
      }));
  testWidgets('04 info kamar', (t) => shot(t, '04-info-kamar', InfoKamar(kamar: kamar, kos: kos, nama: 'Dewi Lestari', kampus: '')));
  testWidgets('05 beranda', (t) => shot(t, '05-beranda',
      shell(Scaffold(appBar: AppBar(title: const Text('Beranda')), body: BerandaKonten(d: d, t: tagihan(StatusTagihan.terbit))), 0)));
  testWidgets('05b beranda menunggu', (t) => shot(t, '05b-beranda-menunggu',
      shell(Scaffold(appBar: AppBar(title: const Text('Beranda')), body: BerandaKonten(d: d, t: tagihan(StatusTagihan.menunggu))), 0)));
  testWidgets('05c beranda terlambat', (t) => shot(t, '05c-beranda-terlambat',
      shell(Scaffold(appBar: AppBar(title: const Text('Beranda')), body: BerandaKonten(d: d, t: tagihan(StatusTagihan.ditolak, hariLagi: -6))), 0)));
  testWidgets('08 metode bayar', (t) => shot(t, '08-metode-bayar', MetodeBayar(d, tagihan(StatusTagihan.terbit))));
  testWidgets('09 bayar digital', (t) => shot(t, '09-bayar-digital', BayarDigital(d, tagihan(StatusTagihan.terbit))));
  testWidgets('10 unggah bukti', (t) => shot(t, '10-unggah-bukti', UnggahBukti(d, tagihan(StatusTagihan.terbit))));
  testWidgets('07 keringanan', (t) => shot(t, '07-keringanan', AjukanKeringanan(d, tagihan(StatusTagihan.terbit))));
  testWidgets('P02 data kos', (t) => shot(t, 'P02-data-kos', const SetupDataKos()));
  testWidgets('P03 data kamar', (t) => shot(t, 'P03-data-kamar', const SetupDataKamar(namaPemilik: 'Ibu Sari', dataKos: {'nama': 'Kos Melati'}), sebelum: () async {
        await t.tap(find.byType(DropdownButtonFormField<int>));
        await t.pumpAndSettle();
        await t.tap(find.text('30 Mbps').last);
        await t.pumpAndSettle();
      }));
  testWidgets('P04 kode gabung', (t) => shot(t, 'P04-kode-gabung', SetupKodeGabung(kamar: [kamar, kamar], namaKos: 'Kos Melati')));
}
