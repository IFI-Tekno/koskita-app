// Render beberapa layar dengan data contoh menjadi PNG (untuk cek tampilan / bahan laporan).
// Jalankan: flutter test tool/screenshots/screens_test.dart --update-goldens
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:koskita/auth/auth_screen.dart';
import 'package:koskita/auth/intro.dart';
import 'package:koskita/core/grafik.dart';
import 'package:koskita/core/ilustrasi.dart';
import 'package:koskita/core/logic.dart';
import 'package:koskita/core/widgets.dart';
import 'package:koskita/pemilik/beranda.dart';
import 'package:koskita/pemilik/laporan.dart';
import 'package:koskita/pemilik/shell.dart';
import 'package:koskita/penyewa/riwayat.dart';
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
  // Ilustrasi SVG dimuat asinkron dari aset: beri waktu lalu gambar ulang.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(milliseconds: 600));
  if (sebelum != null) await sebelum();
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump(const Duration(milliseconds: 600));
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

  testWidgets('00 splash', (t) => shot(t, '00-splash', const SplashKosKita()));
  testWidgets('00a intro', (t) => shot(t, '00a-intro', IntroScreen(onSelesai: () {})));
  testWidgets('00b intro 2', (t) => shot(t, '00b-intro-2', IntroScreen(onSelesai: () {}), sebelum: () async {
        await t.tap(find.text('Lanjut'));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }));
  testWidgets('00c intro 3', (t) => shot(t, '00c-intro-3', IntroScreen(onSelesai: () {}), sebelum: () async {
        await t.tap(find.text('Lanjut'));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        await t.tap(find.text('Lanjut'));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }));
  testWidgets('11 lunas', (t) => shot(t, '11-lunas', LunasScreen(d, bayarContoh)));
  testWidgets('12 bukti terkirim', (t) => shot(t, '12-bukti-terkirim', Builder(builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Unggah Bukti')),
        body: Center(child: KButton.primary('buka', onPressed: () => lembarBerhasil(c, gambar: Gambar.terkirim, judul: 'Bukti transfer terkirim',
            isi: 'Ibu Kos akan mengecek bukti ini. Status tagihan berubah jadi Lunas setelah dikonfirmasi.', tombol: 'Kembali ke Beranda'))))),
      sebelum: () async {
        await t.tap(find.text('buka'));
        await t.pump(const Duration(milliseconds: 600));
      }));
  testWidgets('13 pengajuan terkirim', (t) => shot(t, '13-pengajuan-terkirim',
      const PengajuanTerkirim(judul: 'Perpanjangan waktu bayar', baris: [('Tagihan', 'Desember 2026'), ('Usulan bayar', '6 Jan 2027')])));
  testWidgets('14 riwayat ketepatan', (t) => shot(t, '14-riwayat-ketepatan', Scaffold(
        appBar: AppBar(title: const Text('Riwayat')),
        body: KView(children: [KetepatanBayar(riwayatPenyewa, bulanIni: bulan)]))));
  testWidgets('P05 beranda pemilik', (t) => shot(t, 'P05-beranda-pemilik', shell(Scaffold(
        appBar: AppBar(title: const Text('Beranda Pemilik')),
        body: BerandaPemilikKonten(
          d: PemilikData(pemilik, kos), bulan: bulan, kamar: kamarKos, tagihan: tagihanKos,
          ini: tagihanKos.where((x) => x.bulan == bulan).toList(), cek: const [], ajuanTunggu: const [],
          nunggak: tagihanKos.where((x) => x.menunggak()).toList(), kosong: kamarKos.where((k) => !k.terisi).toList(), keTab: (_) {},
        )), 0)));
  testWidgets('P06 rekap keuangan', (t) => shot(t, 'P06-rekap-keuangan', Scaffold(
        appBar: AppBar(title: const Text('Rekap Keuangan')), body: LaporanKonten(tagihan: tagihanKos, bulanIni: bulan))));
  testWidgets('P06b rekap keuangan bawah', (t) => shot(t, 'P06b-rekap-bawah', Scaffold(
        appBar: AppBar(title: const Text('Rekap Keuangan')), body: LaporanKonten(tagihan: tagihanKos, bulanIni: bulan)),
      sebelum: () async {
        await t.drag(find.byType(ListView), const Offset(0, -700));
        await t.pump(const Duration(milliseconds: 400));
      }));
}

// ---------- Data contoh untuk layar pemilik (hanya untuk render pengujian) ----------
final pemilik = UserProfile(uid: 'o1', nama: 'Ibu Sari', wa: '6281200000001', peran: Peran.pemilik, kosId: 'kos1');
final bayarContoh = Pembayaran(
  id: 'p1', tagihanId: 'kamar07_$bulan', bulan: bulan, kosId: 'kos1', kamarId: 'kamar07', kamarNomor: '07', ownerId: 'o1',
  tenantId: 'u1', tenantNama: 'Dewi Lestari', metode: 'transfer', jumlah: 940000, denda: 0, status: StatusBayar.lunas,
  diputuskan: now, noKuitansi: 'KSK/2612/0007',
);
final _penghuni = ['Dewi Lestari', 'Rizky Pratama', 'Nadia Putri', 'Bagus Saputra', 'Ayu Lestari'];
final kamarKos = [
  for (var i = 1; i <= 6; i++)
    Kamar(
      id: 'k$i', kosId: 'kos1', ownerId: 'o1', nomor: i.toString().padLeft(2, '0'), lantai: i <= 3 ? 1 : 2, sewa: 850000, air: 40000,
      wifiMbps: 10, wifiHarga: 50000, fasilitas: '', kode: 'KODE0$i',
      tenantId: i <= 5 ? 't$i' : null, tenantNama: i <= 5 ? _penghuni[i - 1] : '',
    ),
];
DateTime _tempo(String b) => jatuhTempo(b, 10);
Tagihan _t(int kamar, String b, StatusTagihan s, {int telat = 0}) => Tagihan(
      id: 'k${kamar}_$b', kosId: 'kos1', kamarId: 'k$kamar', kamarNomor: kamar.toString().padLeft(2, '0'), ownerId: 'o1',
      tenantId: 't$kamar', tenantNama: _penghuni[kamar - 1], bulan: b, sewa: 850000, air: 40000, wifi: 50000, wifiMbps: 10,
      jatuhTempo: _tempo(b), masaTenggang: 3, dendaPerHari: 10000, status: s,
      dibayarPada: s == StatusTagihan.lunas ? _tempo(b).add(Duration(days: telat)) : null,
      dendaDibayar: telat > 3 ? (telat - 3) * 10000 : 0,
    );
final _bulan6 = bulanTerakhir(bulan, 6);
final tagihanKos = [
  for (final b in _bulan6.take(5))
    for (var k = 1; k <= (b == _bulan6.first ? 3 : 5); k++) _t(k, b, StatusTagihan.lunas, telat: (k == 3 && b == _bulan6[2]) ? 6 : (k == 2 ? 1 : -2)),
  _t(1, bulan, StatusTagihan.lunas, telat: -3),
  _t(2, bulan, StatusTagihan.lunas, telat: -1),
  _t(3, bulan, StatusTagihan.menunggu),
  _t(4, bulan, StatusTagihan.terbit),
  _t(5, bulan, StatusTagihan.lunas, telat: -2),
];
final riwayatPenyewa = [
  for (final b in _bulan6.skip(1)) _t(1, b, StatusTagihan.lunas, telat: b == _bulan6[3] ? 2 : (b == _bulan6[2] ? 5 : -2)),
];
