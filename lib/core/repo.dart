import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'logic.dart';
import 'models.dart';

/// Semua akses data Firebase ada di sini, supaya layar hanya memanggil fungsi.
class Repo {
  Repo._();
  static final db = FirebaseFirestore.instance;
  static final auth = FirebaseAuth.instance;

  static CollectionReference<Map<String, dynamic>> get users => db.collection('users');
  static CollectionReference<Map<String, dynamic>> get kosCol => db.collection('kos');
  static CollectionReference<Map<String, dynamic>> get kamarCol => db.collection('kamar');
  static CollectionReference<Map<String, dynamic>> get kodeCol => db.collection('kodeGabung');
  static CollectionReference<Map<String, dynamic>> get tagihanCol => db.collection('tagihan');
  static CollectionReference<Map<String, dynamic>> get bayarCol => db.collection('pembayaran');
  static CollectionReference<Map<String, dynamic>> get ajuanCol => db.collection('pengajuan');
  static CollectionReference<Map<String, dynamic>> get chatCol => db.collection('chat');

  static String get uid => auth.currentUser!.uid;

  // ---------------- akun ----------------

  static Future<void> daftar({required String wa, required String sandi, required Peran peran}) async {
    final cred = await auth.createUserWithEmailAndPassword(email: emailDariWa(wa), password: sandi);
    await users.doc(cred.user!.uid).set({'wa': normalisasiWa(wa), 'peran': peran.name, 'nama': '', 'dibuat': FieldValue.serverTimestamp()});
  }

  static Future<void> masuk({required String wa, required String sandi}) =>
      auth.signInWithEmailAndPassword(email: emailDariWa(wa), password: sandi);

  static Future<void> keluar() => auth.signOut();

  /// Pesan error Firebase Auth dalam bahasa Indonesia.
  static String pesanAuth(Object e) {
    if (e is FirebaseAuthException) {
      return switch (e.code) {
        'email-already-in-use' => 'Nomor WhatsApp ini sudah terdaftar. Coba masuk.',
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Nomor WhatsApp atau kata sandi salah.',
        'weak-password' => 'Kata sandi terlalu lemah. Minimal 8 karakter, ada huruf dan angka.',
        'too-many-requests' => 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
        'network-request-failed' => 'Tidak ada koneksi internet.',
        _ => 'Gagal: ${e.message ?? e.code}',
      };
    }
    return 'Terjadi kesalahan: $e';
  }

  static Stream<UserProfile?> profil(String uid) => users.doc(uid).snapshots().map((d) => d.exists ? UserProfile.fromDoc(d) : null);

  static Future<void> ubahProfil({String? nama, String? kampus, Uint8List? foto}) =>
      users.doc(uid).update({'nama': ?nama, 'kampus': ?kampus, if (foto != null) 'foto': Blob(foto)});

  // ---------------- kos & kamar (pemilik) ----------------

  /// Data kelompok kamar dari layar penyiapan.
  static Future<List<Kamar>> buatKos({
    required String namaPemilik,
    required Map<String, dynamic> dataKos,
    required List<Map<String, dynamic>> kamarList,
  }) async {
    final kosRef = kosCol.doc();
    final batch = db.batch();
    batch.set(kosRef, {
      ...dataKos,
      'ownerId': uid,
      'namaPemilik': namaPemilik,
      'paketWifi': paketWifiBawaan.map((p) => p.toMap()).toList(),
      'dibuat': FieldValue.serverTimestamp(),
    });
    batch.update(users.doc(uid), {'nama': namaPemilik, 'kosId': kosRef.id});
    await batch.commit();
    final hasil = <Kamar>[];
    for (final k in kamarList) {
      hasil.add(await tambahKamar(kosRef.id, k));
    }
    return hasil;
  }

  /// Membuat kamar beserta kode gabung unik.
  static Future<Kamar> tambahKamar(String kosId, Map<String, dynamic> data) async {
    final kamarRef = kamarCol.doc();
    for (var percobaan = 0; percobaan < 8; percobaan++) {
      final kode = buatKodeGabung();
      final ok = await db.runTransaction<bool>((tx) async {
        final kodeRef = kodeCol.doc(kode);
        if ((await tx.get(kodeRef)).exists) return false; // kode sudah dipakai kamar lain, coba kode lain
        tx.set(kodeRef, {'kosId': kosId, 'kamarId': kamarRef.id, 'ownerId': uid});
        tx.set(kamarRef, {
          ...data,
          'kosId': kosId,
          'ownerId': uid,
          'kode': kode,
          'tenantId': null,
          'tenantNama': '',
          'dibuat': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (ok) return Kamar.fromDoc(await kamarRef.get());
    }
    throw StateError('Gagal membuat kode gabung unik.');
  }

  static Future<void> gantiKode(Kamar k) async {
    for (var percobaan = 0; percobaan < 8; percobaan++) {
      final kode = buatKodeGabung();
      final ok = await db.runTransaction<bool>((tx) async {
        final baru = kodeCol.doc(kode);
        if ((await tx.get(baru)).exists) return false;
        tx.set(baru, {'kosId': k.kosId, 'kamarId': k.id, 'ownerId': k.ownerId});
        if (k.kode.isNotEmpty) tx.delete(kodeCol.doc(k.kode));
        tx.update(kamarCol.doc(k.id), {'kode': kode});
        return true;
      });
      if (ok) return;
    }
    throw StateError('Gagal membuat kode gabung unik.');
  }

  static Future<void> ubahKamar(String kamarId, Map<String, dynamic> data) => kamarCol.doc(kamarId).update(data);

  static Future<void> hapusKamar(Kamar k) async {
    final batch = db.batch();
    batch.delete(kamarCol.doc(k.id));
    if (k.kode.isNotEmpty) batch.delete(kodeCol.doc(k.kode));
    await batch.commit();
  }

  static Future<void> ubahKos(String kosId, Map<String, dynamic> data) => kosCol.doc(kosId).update(data);

  static Stream<Kos?> kos(String kosId) => kosCol.doc(kosId).snapshots().map((d) => d.exists ? Kos.fromDoc(d) : null);

  static Stream<List<Kamar>> kamarKos(String kosId) => kamarCol.where('kosId', isEqualTo: kosId).snapshots().map((s) {
    final l = s.docs.map(Kamar.fromDoc).toList();
    l.sort((a, b) => a.nomor.compareTo(b.nomor));
    return l;
  });

  static Stream<Kamar?> kamar(String kamarId) => kamarCol.doc(kamarId).snapshots().map((d) => d.exists ? Kamar.fromDoc(d) : null);

  // ---------------- gabung (penyewa) ----------------

  /// Cek kode gabung. Mengembalikan kamar dan kos kalau kode valid dan kamar masih kosong.
  static Future<(Kamar, Kos)?> cekKode(String kode) async {
    final k = await kodeCol.doc(rapikanKode(kode)).get();
    if (!k.exists) return null;
    final kamar = await kamarCol.doc(k.data()!['kamarId'] as String).get();
    final kos = await kosCol.doc(k.data()!['kosId'] as String).get();
    if (!kamar.exists || !kos.exists) return null;
    final km = Kamar.fromDoc(kamar);
    if (km.terisi && km.tenantId != uid) return null;
    return (km, Kos.fromDoc(kos));
  }

  /// Menghubungkan akun penyewa dengan kamar, lalu menerbitkan tagihan bulan ini.
  static Future<void> gabung({required Kamar kamar, required Kos kos, required String nama, required String kampus}) async {
    await db.runTransaction((tx) async {
      final ref = kamarCol.doc(kamar.id);
      final snap = await tx.get(ref);
      final tenant = snap.data()?['tenantId'];
      if (tenant != null && tenant != uid) throw StateError('Kamar ini sudah ditempati penyewa lain.');
      tx.update(ref, {'tenantId': uid, 'tenantNama': nama, 'tenantSejak': FieldValue.serverTimestamp()});
      tx.update(users.doc(uid), {
        'nama': nama,
        'kampus': kampus,
        'kosId': kos.id,
        'kamarId': kamar.id,
        'ownerId': kos.ownerId,
        'bergabung': FieldValue.serverTimestamp(),
      });
    });
    final km = Kamar.fromDoc(await kamarCol.doc(kamar.id).get());
    await pastikanTagihan(kos, km, kunciBulan(DateTime.now()));
  }

  // ---------------- tagihan ----------------

  /// Terbitkan tagihan bulan [bulan] untuk kamar kalau belum ada (ID tetap, jadi tidak ganda).
  static Future<void> pastikanTagihan(Kos kos, Kamar kamar, String bulan) async {
    if (kamar.tenantId == null) return;
    final ref = tagihanCol.doc(idTagihan(kamar.id, bulan));
    final ada = await ref.get();
    if (ada.exists) return;
    // Penyewa yang pindah kamar di tengah bulan sudah punya tagihan bulan ini di kamar lama: jangan ditagih dua kali.
    var q = tagihanCol.where('tenantId', isEqualTo: kamar.tenantId).where('bulan', isEqualTo: bulan);
    if (uid != kamar.tenantId) q = q.where('ownerId', isEqualTo: uid);
    if ((await q.limit(1).get()).docs.isNotEmpty) return;
    await ref.set({
      'kosId': kos.id,
      'kamarId': kamar.id,
      'kamarNomor': kamar.nomor,
      'ownerId': kos.ownerId,
      'tenantId': kamar.tenantId,
      'tenantNama': kamar.tenantNama,
      'bulan': bulan,
      'sewa': kamar.sewa,
      'air': kamar.air,
      'wifi': kamar.wifiHarga,
      'wifiMbps': kamar.wifiMbps,
      'jatuhTempo': Timestamp.fromDate(jatuhTempo(bulan, kos.tanggalJatuhTempo)),
      'masaTenggang': kos.masaTenggang,
      'dendaPerHari': kos.dendaPerHari,
      'status': 'terbit',
      'paymentId': null,
      'dibuat': FieldValue.serverTimestamp(),
    });
  }

  /// Tagihan bulan berjalan milik penyewa (apa pun kamarnya).
  static Future<Tagihan?> tagihanBulanIni(String tenantId) async {
    final s = await tagihanCol.where('tenantId', isEqualTo: tenantId).where('bulan', isEqualTo: kunciBulan(DateTime.now())).limit(1).get();
    return s.docs.isEmpty ? null : Tagihan.fromDoc(s.docs.first);
  }

  static Stream<Tagihan?> tagihan(String id) => tagihanCol.doc(id).snapshots().map((d) => d.exists ? Tagihan.fromDoc(d) : null);

  static Stream<List<Tagihan>> tagihanPenyewa(String tenantId) => tagihanCol.where('tenantId', isEqualTo: tenantId).snapshots().map((s) {
    final l = s.docs.map(Tagihan.fromDoc).toList();
    l.sort((a, b) => b.bulan.compareTo(a.bulan));
    return l;
  });

  static Stream<List<Tagihan>> tagihanPemilik(String ownerId) => tagihanCol.where('ownerId', isEqualTo: ownerId).snapshots().map((s) {
    final l = s.docs.map(Tagihan.fromDoc).toList();
    l.sort((a, b) => b.bulan.compareTo(a.bulan));
    return l;
  });

  // ---------------- pembayaran ----------------

  static Map<String, dynamic> _bayarDasar(Tagihan t, String metode) => {
    'tagihanId': t.id,
    'bulan': t.bulan,
    'kosId': t.kosId,
    'kamarId': t.kamarId,
    'kamarNomor': t.kamarNomor,
    'ownerId': t.ownerId,
    'tenantId': t.tenantId,
    'tenantNama': t.tenantNama,
    'metode': metode,
    'jumlah': t.totalDenganDenda(),
    'denda': t.denda(),
    'dibuat': FieldValue.serverTimestamp(),
  };

  /// Kirim bukti transfer (foto sudah diperkecil) atau catat bayar tunai. Status tagihan jadi menunggu.
  static Future<void> kirimPembayaran(Tagihan t, {required String metode, Uint8List? foto, DateTime? tanggalTransfer}) async {
    final ref = bayarCol.doc();
    final batch = db.batch();
    batch.set(ref, {
      ..._bayarDasar(t, metode),
      'status': 'menunggu',
      if (foto != null) 'foto': Blob(foto),
      if (tanggalTransfer != null) 'tanggalTransfer': Timestamp.fromDate(tanggalTransfer),
    });
    batch.update(tagihanCol.doc(t.id), {'status': 'menunggu', 'paymentId': ref.id, 'metode': metode});
    await batch.commit();
  }

  /// Bayar digital (mode simulasi): langsung lunas, tidak ada uang sungguhan.
  static Future<Pembayaran> bayarDigitalSimulasi(Tagihan t) async {
    final ref = bayarCol.doc();
    final denda = t.denda();
    final batch = db.batch();
    batch.set(ref, {
      ..._bayarDasar(t, 'digital'),
      'status': 'lunas',
      'diputuskan': FieldValue.serverTimestamp(),
      'noKuitansi': nomorKuitansi(t.bulan, t.kamarNomor),
    });
    batch.update(tagihanCol.doc(t.id), {
      'status': 'lunas',
      'paymentId': ref.id,
      'metode': 'digital',
      'dibayarPada': FieldValue.serverTimestamp(),
      'dendaDibayar': denda,
    });
    await batch.commit();
    return Pembayaran.fromDoc(await ref.get());
  }

  /// Pemilik menerima pembayaran: status lunas dan kuitansi digital terbit.
  static Future<void> terimaPembayaran(Pembayaran p) async {
    final batch = db.batch();
    batch.update(bayarCol.doc(p.id), {
      'status': 'lunas',
      'diputuskan': FieldValue.serverTimestamp(),
      'noKuitansi': nomorKuitansi(p.bulan, p.kamarNomor),
    });
    batch.update(tagihanCol.doc(p.tagihanId), {
      'status': 'lunas',
      'paymentId': p.id,
      'dibayarPada': FieldValue.serverTimestamp(),
      'dendaDibayar': p.denda,
    });
    await batch.commit();
  }

  /// Pemilik menolak pembayaran dengan alasan. Tagihan kembali belum lunas (ditolak).
  static Future<void> tolakPembayaran(Pembayaran p, String alasan) async {
    final batch = db.batch();
    batch.update(bayarCol.doc(p.id), {'status': 'ditolak', 'alasan': alasan, 'diputuskan': FieldValue.serverTimestamp()});
    batch.update(tagihanCol.doc(p.tagihanId), {'status': 'ditolak', 'paymentId': p.id});
    await batch.commit();
  }

  static Stream<Pembayaran?> pembayaran(String id) => bayarCol.doc(id).snapshots().map((d) => d.exists ? Pembayaran.fromDoc(d) : null);

  static Stream<List<Pembayaran>> _urut(Query<Map<String, dynamic>> q) => q.snapshots().map((s) {
    final l = s.docs.map(Pembayaran.fromDoc).toList();
    l.sort((a, b) => (b.dibuat ?? DateTime(2100)).compareTo(a.dibuat ?? DateTime(2100)));
    return l;
  });

  static Stream<List<Pembayaran>> pembayaranPenyewa(String tenantId) => _urut(bayarCol.where('tenantId', isEqualTo: tenantId));
  static Stream<List<Pembayaran>> pembayaranPemilik(String ownerId) => _urut(bayarCol.where('ownerId', isEqualTo: ownerId));
  static Stream<List<Pembayaran>> pembayaranTagihan(String tagihanId, String tenantOrOwnerField, String id) =>
      _urut(bayarCol.where('tagihanId', isEqualTo: tagihanId).where(tenantOrOwnerField, isEqualTo: id));

  // ---------------- pengajuan ----------------

  static Future<void> ajukan(UserProfile u, Kamar kamar, JenisPengajuan jenis, Map<String, dynamic> detail) => ajuanCol.add({
    'kosId': kamar.kosId,
    'ownerId': kamar.ownerId,
    'tenantId': u.uid,
    'tenantNama': u.nama,
    'kamarId': kamar.id,
    'kamarNomor': kamar.nomor,
    'jenis': jenis.name,
    'detail': detail,
    'status': 'menunggu',
    'dibuat': FieldValue.serverTimestamp(),
  });

  static Future<void> batalkanPengajuan(String id) => ajuanCol.doc(id).delete();

  static Stream<List<Pengajuan>> _ajuan(Query<Map<String, dynamic>> q) => q.snapshots().map((s) {
    final l = s.docs.map(Pengajuan.fromDoc).toList();
    l.sort((a, b) => (b.dibuat ?? DateTime(2100)).compareTo(a.dibuat ?? DateTime(2100)));
    return l;
  });

  static Stream<List<Pengajuan>> pengajuanPenyewa(String tenantId) => _ajuan(ajuanCol.where('tenantId', isEqualTo: tenantId));
  static Stream<List<Pengajuan>> pengajuanPemilik(String ownerId) => _ajuan(ajuanCol.where('ownerId', isEqualTo: ownerId));

  /// Pemilik menyetujui pengajuan dan menerapkan akibatnya.
  static Future<void> setujui(Pengajuan a) async {
    switch (a.jenis) {
      case JenisPengajuan.keringanan:
        {
          final sampai = (a.detail['tanggal'] as Timestamp?)?.toDate();
          final tagihanId = a.detail['tagihanId'] as String?;
          final batch = db.batch();
          if (sampai != null && tagihanId != null) {
            batch.update(tagihanCol.doc(tagihanId), {'ditangguhkanSampai': Timestamp.fromDate(sampai)});
          }
          batch.update(ajuanCol.doc(a.id), {'status': 'disetujui', 'diputuskan': FieldValue.serverTimestamp()});
          await batch.commit();
        }
      case JenisPengajuan.wifi:
        {
          final mbps = (a.detail['mbps'] as num).toInt();
          final harga = (a.detail['harga'] as num).toInt();
          final batch = db.batch();
          batch.update(kamarCol.doc(a.kamarId), {'wifiMbps': mbps, 'wifiHarga': harga});
          batch.update(ajuanCol.doc(a.id), {'status': 'disetujui', 'diputuskan': FieldValue.serverTimestamp()});
          await batch.commit();
        }
      case JenisPengajuan.pindah:
        final tujuan = a.detail['kamarTujuanId'] as String;
        await db.runTransaction((tx) async {
          final t = await tx.get(kamarCol.doc(tujuan));
          if (t.data()?['tenantId'] != null) throw StateError('Kamar tujuan sudah terisi.');
          final asal = await tx.get(kamarCol.doc(a.kamarId));
          tx.update(kamarCol.doc(tujuan), {
            'tenantId': a.tenantId,
            'tenantNama': a.tenantNama,
            'tenantSejak': asal.data()?['tenantSejak'] ?? FieldValue.serverTimestamp(),
          });
          tx.update(kamarCol.doc(a.kamarId), {'tenantId': null, 'tenantNama': '', 'tenantSejak': null});
          tx.update(users.doc(a.tenantId), {'kamarId': tujuan});
          tx.update(ajuanCol.doc(a.id), {'status': 'disetujui', 'diputuskan': FieldValue.serverTimestamp()});
        });
    }
  }

  static Future<void> tolakPengajuan(Pengajuan a, String alasan) =>
      ajuanCol.doc(a.id).update({'status': 'ditolak', 'alasanTolak': alasan, 'diputuskan': FieldValue.serverTimestamp()});

  // ---------------- chat ----------------

  static String idChat(String kosId, String tenantId) => '${kosId}_$tenantId';

  static Future<void> kirimPesan({
    required String kosId,
    required String ownerId,
    required String tenantId,
    required String tenantNama,
    required String kamarNomor,
    required String teks,
    bool keluhan = false,
    Uint8List? lampiran,
  }) async {
    final thread = chatCol.doc(idChat(kosId, tenantId));
    final batch = db.batch();
    batch.set(thread, {
      'kosId': kosId,
      'ownerId': ownerId,
      'tenantId': tenantId,
      'tenantNama': tenantNama,
      'kamarNomor': kamarNomor,
      'terakhir': keluhan ? 'Keluhan: $teks' : (teks.isEmpty && lampiran != null ? 'Foto' : teks),
      'terakhirPada': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(thread.collection('pesan').doc(), {
      'dari': uid,
      'teks': teks,
      'keluhan': keluhan,
      if (lampiran != null) 'lampiran': Blob(lampiran),
      'waktu': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  static Stream<List<Pesan>> pesan(String threadId) =>
      chatCol.doc(threadId).collection('pesan').orderBy('waktu').snapshots().map((s) => s.docs.map(Pesan.fromDoc).toList());

  static Stream<List<ChatThread>> chatPemilik(String ownerId) => chatCol.where('ownerId', isEqualTo: ownerId).snapshots().map((s) {
    final l = s.docs.map(ChatThread.fromDoc).toList();
    l.sort((a, b) => (b.terakhirPada ?? DateTime(2100)).compareTo(a.terakhirPada ?? DateTime(2100)));
    return l;
  });
}
