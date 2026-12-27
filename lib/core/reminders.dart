import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'format.dart';
import 'models.dart';

/// Pengaturan pengingat yang disimpan lokal di perangkat (shared_preferences).
class PengaturanPengingat {
  bool aktif;
  bool h3;
  bool h1;
  bool h0;
  int jam;
  int menit;
  bool statusBayar;
  bool pesan;

  PengaturanPengingat({
    this.aktif = true,
    this.h3 = true,
    this.h1 = true,
    this.h0 = false,
    this.jam = 9,
    this.menit = 0,
    this.statusBayar = true,
    this.pesan = true,
  });

  static Future<PengaturanPengingat> muat() async {
    final p = await SharedPreferences.getInstance();
    return PengaturanPengingat(
      aktif: p.getBool('pengingat_aktif') ?? true,
      h3: p.getBool('pengingat_h3') ?? true,
      h1: p.getBool('pengingat_h1') ?? true,
      h0: p.getBool('pengingat_h0') ?? false,
      jam: p.getInt('pengingat_jam') ?? 9,
      menit: p.getInt('pengingat_menit') ?? 0,
      statusBayar: p.getBool('notif_status') ?? true,
      pesan: p.getBool('notif_pesan') ?? true,
    );
  }

  Future<void> simpan() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('pengingat_aktif', aktif);
    await p.setBool('pengingat_h3', h3);
    await p.setBool('pengingat_h1', h1);
    await p.setBool('pengingat_h0', h0);
    await p.setInt('pengingat_jam', jam);
    await p.setInt('pengingat_menit', menit);
    await p.setBool('notif_status', statusBayar);
    await p.setBool('notif_pesan', pesan);
  }
}

/// Notifikasi lokal pengingat jatuh tempo (flutter_local_notifications).
class Pengingat {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _siap = false;

  static const _channel = AndroidNotificationDetails(
    'pengingat_tagihan',
    'Pengingat tagihan',
    channelDescription: 'Pengingat sebelum dan pada hari jatuh tempo tagihan kos',
    importance: Importance.high,
    priority: Priority.high,
  );

  static Future<void> init() async {
    if (_siap || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      // KosKita dipakai di Yogyakarta, jadi zona waktunya WIB.
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      await _plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      _siap = true;
    } catch (e) {
      debugPrint('Pengingat tidak aktif: $e');
    }
  }

  /// Minta izin notifikasi (Android 13+).
  static Future<bool> mintaIzin() async {
    if (kIsWeb) return false;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// Jadwalkan ulang pengingat untuk tagihan berjalan. Dipanggil saat beranda penyewa dibuka.
  static Future<void> jadwalkan(Tagihan? t) async {
    await init();
    if (!_siap) return;
    for (final id in [1003, 1001, 1000]) {
      await _plugin.cancel(id: id);
    }
    if (t == null || t.lunas || t.status == StatusTagihan.menunggu) return;
    final s = await PengaturanPengingat.muat();
    if (!s.aktif) return;
    final due = t.ditangguhkanSampai ?? t.jatuhTempo;
    final rencana = <(int, int, bool)>[(1003, 3, s.h3), (1001, 1, s.h1), (1000, 0, s.h0)];
    final now = tz.TZDateTime.now(tz.local);
    for (final (id, hari, aktif) in rencana) {
      if (!aktif) continue;
      final d = due.subtract(Duration(days: hari));
      final kapan = tz.TZDateTime(tz.local, d.year, d.month, d.day, s.jam, s.menit);
      if (kapan.isBefore(now)) continue;
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: kapan,
        notificationDetails: const NotificationDetails(android: _channel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: hari == 0 ? 'Hari ini jatuh tempo' : 'Jatuh tempo $hari hari lagi',
        body: 'Tagihan ${namaBulan(t.bulan)} ${rp(t.total)} jatuh tempo ${tgl(due)}. Bayar lewat KosKita.',
      );
    }
  }

  /// Notifikasi langsung (misalnya saat status pembayaran berubah).
  static Future<void> tampilkan(int id, String judul, String isi) async {
    await init();
    if (!_siap) return;
    await _plugin.show(
      id: id,
      title: judul,
      body: isi,
      notificationDetails: const NotificationDetails(android: _channel),
    );
  }
}
