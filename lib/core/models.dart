import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'logic.dart';

DateTime? _dt(dynamic v) => v is Timestamp ? v.toDate() : (v is DateTime ? v : null);
int _int(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;
String _str(dynamic v, [String d = '']) => v is String ? v : d;
Uint8List? _bytes(dynamic v) => v is Blob ? v.bytes : null;

enum Peran { penyewa, pemilik }

class UserProfile {
  final String uid;
  final String nama;
  final String wa; // 62xxxxxxxx
  final Peran peran;
  final String kampus;
  final String? kosId;
  final String? kamarId;
  final String? ownerId;
  final Uint8List? foto;
  final DateTime? bergabung;

  UserProfile({
    required this.uid,
    required this.nama,
    required this.wa,
    required this.peran,
    this.kampus = '',
    this.kosId,
    this.kamarId,
    this.ownerId,
    this.foto,
    this.bergabung,
  });

  bool get isPemilik => peran == Peran.pemilik;

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return UserProfile(
      uid: d.id,
      nama: _str(m['nama']),
      wa: _str(m['wa']),
      peran: m['peran'] == 'pemilik' ? Peran.pemilik : Peran.penyewa,
      kampus: _str(m['kampus']),
      kosId: m['kosId'] as String?,
      kamarId: m['kamarId'] as String?,
      ownerId: m['ownerId'] as String?,
      foto: _bytes(m['foto']),
      bergabung: _dt(m['bergabung']),
    );
  }
}

class PaketWifi {
  final int mbps;
  final int harga;
  const PaketWifi(this.mbps, this.harga);
  Map<String, dynamic> toMap() => {'mbps': mbps, 'harga': harga};
  static PaketWifi fromMap(Map m) => PaketWifi(_int(m['mbps']), _int(m['harga']));
}

const paketWifiBawaan = [PaketWifi(10, 50000), PaketWifi(20, 75000), PaketWifi(30, 100000)];

class Kos {
  final String id;
  final String ownerId;
  final String nama;
  final String alamat;
  final String namaPemilik;
  final int tanggalJatuhTempo;
  final int masaTenggang;
  final int dendaPerHari;
  final String bank;
  final String noRekening;
  final String atasNama;
  final List<PaketWifi> paketWifi;
  final String fasilitasBersama;

  Kos({
    required this.id,
    required this.ownerId,
    required this.nama,
    required this.alamat,
    required this.namaPemilik,
    required this.tanggalJatuhTempo,
    required this.masaTenggang,
    required this.dendaPerHari,
    required this.bank,
    required this.noRekening,
    required this.atasNama,
    required this.paketWifi,
    this.fasilitasBersama = '',
  });

  factory Kos.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    final paket = (m['paketWifi'] as List?)?.map((e) => PaketWifi.fromMap(e as Map)).toList() ?? paketWifiBawaan;
    return Kos(
      id: d.id,
      ownerId: _str(m['ownerId']),
      nama: _str(m['nama']),
      alamat: _str(m['alamat']),
      namaPemilik: _str(m['namaPemilik']),
      tanggalJatuhTempo: _int(m['tanggalJatuhTempo'], 10),
      masaTenggang: _int(m['masaTenggang'], 3),
      dendaPerHari: _int(m['dendaPerHari'], 10000),
      bank: _str(m['bank']),
      noRekening: _str(m['noRekening']),
      atasNama: _str(m['atasNama']),
      paketWifi: paket,
      fasilitasBersama: _str(m['fasilitasBersama']),
    );
  }

  int hargaWifi(int mbps) =>
      paketWifi.firstWhere((p) => p.mbps == mbps, orElse: () => paketWifi.isEmpty ? const PaketWifi(10, 0) : paketWifi.first).harga;
}

class Kamar {
  final String id;
  final String kosId;
  final String ownerId;
  final String nomor;
  final int lantai;
  final int sewa;
  final int air;
  final int wifiMbps;
  final int wifiHarga;
  final String fasilitas;
  final String kode;
  final String? tenantId;
  final String tenantNama;
  final DateTime? tenantSejak;

  Kamar({
    required this.id,
    required this.kosId,
    required this.ownerId,
    required this.nomor,
    required this.lantai,
    required this.sewa,
    required this.air,
    required this.wifiMbps,
    required this.wifiHarga,
    required this.fasilitas,
    required this.kode,
    this.tenantId,
    this.tenantNama = '',
    this.tenantSejak,
  });

  bool get terisi => tenantId != null;
  int get totalBulanan => sewa + air + wifiHarga;

  factory Kamar.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Kamar(
      id: d.id,
      kosId: _str(m['kosId']),
      ownerId: _str(m['ownerId']),
      nomor: _str(m['nomor']),
      lantai: _int(m['lantai'], 1),
      sewa: _int(m['sewa']),
      air: _int(m['air']),
      wifiMbps: _int(m['wifiMbps'], 10),
      wifiHarga: _int(m['wifiHarga']),
      fasilitas: _str(m['fasilitas']),
      kode: _str(m['kode']),
      tenantId: m['tenantId'] as String?,
      tenantNama: _str(m['tenantNama']),
      tenantSejak: _dt(m['tenantSejak']),
    );
  }
}

/// Status tagihan: terbit -> menunggu (bukti/tunai dikirim) -> lunas, atau ditolak.
enum StatusTagihan { terbit, menunggu, ditolak, lunas }

StatusTagihan _statusTagihan(dynamic v) => switch (v) {
  'menunggu' => StatusTagihan.menunggu,
  'ditolak' => StatusTagihan.ditolak,
  'lunas' => StatusTagihan.lunas,
  _ => StatusTagihan.terbit,
};

class Tagihan {
  final String id;
  final String kosId;
  final String kamarId;
  final String kamarNomor;
  final String ownerId;
  final String tenantId;
  final String tenantNama;
  final String bulan;
  final int sewa;
  final int air;
  final int wifi;
  final int wifiMbps;
  final DateTime jatuhTempo;
  final int masaTenggang;
  final int dendaPerHari;
  final StatusTagihan status;
  final String? paymentId;
  final String? metode;
  final DateTime? ditangguhkanSampai;
  final DateTime? dibayarPada;
  final int dendaDibayar;

  Tagihan({
    required this.id,
    required this.kosId,
    required this.kamarId,
    required this.kamarNomor,
    required this.ownerId,
    required this.tenantId,
    required this.tenantNama,
    required this.bulan,
    required this.sewa,
    required this.air,
    required this.wifi,
    required this.wifiMbps,
    required this.jatuhTempo,
    required this.masaTenggang,
    required this.dendaPerHari,
    required this.status,
    this.paymentId,
    this.metode,
    this.ditangguhkanSampai,
    this.dibayarPada,
    this.dendaDibayar = 0,
  });

  int get total => sewa + air + wifi;
  bool get lunas => status == StatusTagihan.lunas;

  /// Denda saat ini (dihitung, tidak disimpan). Kalau sudah lunas, pakai denda yang tercatat saat bayar.
  int denda([DateTime? now]) => lunas
      ? dendaDibayar
      : hitungDenda(
          jatuhTempo: jatuhTempo,
          masaTenggang: masaTenggang,
          dendaPerHari: dendaPerHari,
          hariIni: now ?? DateTime.now(),
          ditangguhkanSampai: ditangguhkanSampai,
        );

  int totalDenganDenda([DateTime? now]) => total + denda(now);

  /// Menunggak: belum lunas dan sudah lewat masa tenggang.
  bool menunggak([DateTime? now]) => !lunas && denda(now) > 0;

  factory Tagihan.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Tagihan(
      id: d.id,
      kosId: _str(m['kosId']),
      kamarId: _str(m['kamarId']),
      kamarNomor: _str(m['kamarNomor']),
      ownerId: _str(m['ownerId']),
      tenantId: _str(m['tenantId']),
      tenantNama: _str(m['tenantNama']),
      bulan: _str(m['bulan']),
      sewa: _int(m['sewa']),
      air: _int(m['air']),
      wifi: _int(m['wifi']),
      wifiMbps: _int(m['wifiMbps'], 10),
      jatuhTempo: _dt(m['jatuhTempo']) ?? DateTime.now(),
      masaTenggang: _int(m['masaTenggang'], 3),
      dendaPerHari: _int(m['dendaPerHari']),
      status: _statusTagihan(m['status']),
      paymentId: m['paymentId'] as String?,
      metode: m['metode'] as String?,
      ditangguhkanSampai: _dt(m['ditangguhkanSampai']),
      dibayarPada: _dt(m['dibayarPada']),
      dendaDibayar: _int(m['dendaDibayar']),
    );
  }
}

enum StatusBayar { menunggu, lunas, ditolak }

class Pembayaran {
  final String id;
  final String tagihanId;
  final String bulan;
  final String kosId;
  final String kamarId;
  final String kamarNomor;
  final String ownerId;
  final String tenantId;
  final String tenantNama;
  final String metode; // transfer | tunai | digital
  final int jumlah;
  final int denda;
  final DateTime? tanggalTransfer;
  final Uint8List? foto;
  final StatusBayar status;
  final String alasan;
  final DateTime? dibuat;
  final DateTime? diputuskan;
  final String noKuitansi;

  Pembayaran({
    required this.id,
    required this.tagihanId,
    required this.bulan,
    required this.kosId,
    required this.kamarId,
    required this.kamarNomor,
    required this.ownerId,
    required this.tenantId,
    required this.tenantNama,
    required this.metode,
    required this.jumlah,
    required this.denda,
    required this.status,
    this.tanggalTransfer,
    this.foto,
    this.alasan = '',
    this.dibuat,
    this.diputuskan,
    this.noKuitansi = '',
  });

  String get namaMetode => switch (metode) {
    'transfer' => 'Transfer bank',
    'tunai' => 'Tunai',
    'digital' => 'QRIS / virtual account',
    _ => metode,
  };

  factory Pembayaran.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Pembayaran(
      id: d.id,
      tagihanId: _str(m['tagihanId']),
      bulan: _str(m['bulan']),
      kosId: _str(m['kosId']),
      kamarId: _str(m['kamarId']),
      kamarNomor: _str(m['kamarNomor']),
      ownerId: _str(m['ownerId']),
      tenantId: _str(m['tenantId']),
      tenantNama: _str(m['tenantNama']),
      metode: _str(m['metode']),
      jumlah: _int(m['jumlah']),
      denda: _int(m['denda']),
      tanggalTransfer: _dt(m['tanggalTransfer']),
      foto: _bytes(m['foto']),
      status: switch (m['status']) {
        'lunas' => StatusBayar.lunas,
        'ditolak' => StatusBayar.ditolak,
        _ => StatusBayar.menunggu,
      },
      alasan: _str(m['alasan']),
      dibuat: _dt(m['dibuat']),
      diputuskan: _dt(m['diputuskan']),
      noKuitansi: _str(m['noKuitansi']),
    );
  }
}

enum JenisPengajuan { keringanan, pindah, wifi }

class Pengajuan {
  final String id;
  final String kosId;
  final String ownerId;
  final String tenantId;
  final String tenantNama;
  final String kamarId;
  final String kamarNomor;
  final JenisPengajuan jenis;
  final Map<String, dynamic> detail;
  final String status; // menunggu | disetujui | ditolak
  final String alasanTolak;
  final DateTime? dibuat;

  Pengajuan({
    required this.id,
    required this.kosId,
    required this.ownerId,
    required this.tenantId,
    required this.tenantNama,
    required this.kamarId,
    required this.kamarNomor,
    required this.jenis,
    required this.detail,
    required this.status,
    this.alasanTolak = '',
    this.dibuat,
  });

  String get judul => switch (jenis) {
    JenisPengajuan.keringanan => 'Keringanan',
    JenisPengajuan.pindah => 'Pindah kamar',
    JenisPengajuan.wifi => 'Paket wifi',
  };

  bool get menunggu => status == 'menunggu';

  factory Pengajuan.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Pengajuan(
      id: d.id,
      kosId: _str(m['kosId']),
      ownerId: _str(m['ownerId']),
      tenantId: _str(m['tenantId']),
      tenantNama: _str(m['tenantNama']),
      kamarId: _str(m['kamarId']),
      kamarNomor: _str(m['kamarNomor']),
      jenis: switch (m['jenis']) {
        'pindah' => JenisPengajuan.pindah,
        'wifi' => JenisPengajuan.wifi,
        _ => JenisPengajuan.keringanan,
      },
      detail: Map<String, dynamic>.from((m['detail'] as Map?) ?? {}),
      status: _str(m['status'], 'menunggu'),
      alasanTolak: _str(m['alasanTolak']),
      dibuat: _dt(m['dibuat']),
    );
  }
}

class ChatThread {
  final String id;
  final String kosId;
  final String ownerId;
  final String tenantId;
  final String tenantNama;
  final String kamarNomor;
  final String terakhir;
  final DateTime? terakhirPada;

  ChatThread({
    required this.id,
    required this.kosId,
    required this.ownerId,
    required this.tenantId,
    required this.tenantNama,
    required this.kamarNomor,
    required this.terakhir,
    this.terakhirPada,
  });

  factory ChatThread.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return ChatThread(
      id: d.id,
      kosId: _str(m['kosId']),
      ownerId: _str(m['ownerId']),
      tenantId: _str(m['tenantId']),
      tenantNama: _str(m['tenantNama']),
      kamarNomor: _str(m['kamarNomor']),
      terakhir: _str(m['terakhir']),
      terakhirPada: _dt(m['terakhirPada']),
    );
  }
}

class Pesan {
  final String id;
  final String dari;
  final String teks;
  final bool keluhan;
  final Uint8List? lampiran;
  final DateTime? waktu;

  Pesan({required this.id, required this.dari, required this.teks, required this.keluhan, this.lampiran, this.waktu});

  factory Pesan.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Pesan(
      id: d.id,
      dari: _str(m['dari']),
      teks: _str(m['teks']),
      keluhan: m['keluhan'] == true,
      lampiran: _bytes(m['lampiran']),
      waktu: _dt(m['waktu']),
    );
  }
}
