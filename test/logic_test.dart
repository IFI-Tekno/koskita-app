import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:koskita/core/grafik.dart';
import 'package:koskita/core/logic.dart';

void main() {
  group('denda = maks(0, hari terlambat - masa tenggang) x denda per hari', () {
    final due = DateTime(2026, 11, 10);

    test('belum jatuh tempo: tidak ada denda', () {
      expect(hitungDenda(jatuhTempo: due, masaTenggang: 3, dendaPerHari: 10000, hariIni: DateTime(2026, 11, 5)), 0);
    });

    test('masih dalam masa tenggang: tidak ada denda', () {
      expect(hitungDenda(jatuhTempo: due, masaTenggang: 3, dendaPerHari: 10000, hariIni: DateTime(2026, 11, 13)), 0);
    });

    test('contoh dokumen: bayar 15 Nov, lewat 2 hari dari masa tenggang = Rp 20.000', () {
      expect(hitungDenda(jatuhTempo: due, masaTenggang: 3, dendaPerHari: 10000, hariIni: DateTime(2026, 11, 15, 22, 30)), 20000);
    });

    test('keringanan disetujui sampai 15 Nov: tidak ada denda sampai tanggal itu', () {
      final sampai = DateTime(2026, 11, 15);
      expect(hitungDenda(jatuhTempo: due, masaTenggang: 3, dendaPerHari: 10000, hariIni: sampai, ditangguhkanSampai: sampai), 0);
      expect(hitungDenda(jatuhTempo: due, masaTenggang: 3, dendaPerHari: 10000, hariIni: DateTime(2026, 11, 17), ditangguhkanSampai: sampai), 20000);
    });
  });

  test('ID tagihan tetap per kamar per bulan', () {
    expect(idTagihan('kamar07', kunciBulan(DateTime(2026, 11, 20))), 'kamar07_2026-11');
  });

  test('jatuh tempo dibatasi tanggal 1-28', () {
    expect(jatuhTempo('2027-02', 31), DateTime(2027, 2, 28));
    expect(jatuhTempo('2026-11', 10), DateTime(2026, 11, 10));
  });

  test('kode gabung 6 karakter tanpa huruf/angka yang mirip', () {
    final r = Random(7);
    for (var i = 0; i < 200; i++) {
      final k = buatKodeGabung(r);
      expect(k.length, 6);
      expect(RegExp(r'^[A-HJ-NP-Z2-9]{6}$').hasMatch(k), isTrue, reason: k);
    }
    expect(rapikanKode(' k7m-4qz '), 'K7M4QZ');
  });

  test('nomor WhatsApp dinormalkan', () {
    expect(normalisasiWa('0812-3456-7890'), '6281234567890');
    expect(normalisasiWa('+62 812 3456 7890'), '6281234567890');
    expect(emailDariWa('0812 3456 7890'), '6281234567890@koskita.app');
    expect(waValid('0812'), isFalse);
    expect(waValid('081234567890'), isTrue);
    expect(tampilWa('6281234567890'), '0812 3456 7890');
  });

  test('nomor kuitansi', () {
    expect(nomorKuitansi('2026-11', '07'), 'KSK/2611/0007');
  });

  test('rentang nomor kamar', () {
    expect(nomorKamarRentang(1, 3), ['01', '02', '03']);
    expect(nomorKamarRentang(5, 2), isEmpty);
  });

  test('bulanTerakhir melewati pergantian tahun', () {
    expect(bulanTerakhir('2027-02', 4), ['2026-11', '2026-12', '2027-01', '2027-02']);
  });

  test('rpSingkat untuk label diagram', () {
    expect(rpSingkat(940000), '940rb');
    expect(rpSingkat(2820000), '2,8jt');
    expect(rpSingkat(4000000), '4jt');
    expect(rpSingkat(12500000), '13jt');
  });
}
