
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'logic.dart';
import 'theme.dart';
import 'widgets.dart';

/// Ambil foto lewat kamera atau galeri, sesuai Tabel 2.4 dokumen rancangan:
/// 1) lembar pilihan Ambil foto / Pilih dari galeri,
/// 2) cek izin kamera, jelaskan kegunaannya kalau ditolak dan tawarkan galeri atau pengaturan,
/// 3) foto diperkecil (lebar maks 1080 px, kualitas 70%) dan dicek ukurannya.
class PhotoPicker {
  static final _picker = ImagePicker();

  static Future<Uint8List?> pilih(BuildContext context, {String judul = 'Tambah bukti transfer'}) async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: K.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(K.rCard))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(judul, style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 12),
              KListItem(
                leading: const Icon(Icons.photo_camera_outlined, color: K.accent),
                title: 'Ambil foto',
                subtitle: 'Pakai kamera ponsel',
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              KListItem(
                leading: const Icon(Icons.photo_library_outlined, color: K.accent),
                title: 'Pilih dari galeri',
                subtitle: 'Foto atau tangkapan layar yang sudah ada',
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              const SizedBox(height: 8),
              KButton.secondary('Batal', onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
      ),
    );
    if (sumber == null || !context.mounted) return null;
    if (sumber == ImageSource.camera) {
      final boleh = await _izinKamera(context);
      if (!context.mounted) return null;
      if (boleh == _Izin.galeri) return _ambil(context, ImageSource.gallery);
      if (boleh != _Izin.ok) return null;
    }
    return _ambil(context, sumber);
  }

  static Future<_Izin> _izinKamera(BuildContext context) async {
    // Di browser, izin kamera diminta oleh browser sendiri saat kamera dibuka.
    if (kIsWeb) return _Izin.ok;
    var status = await Permission.camera.status;
    if (status.isGranted) return _Izin.ok;
    status = await Permission.camera.request();
    if (status.isGranted) return _Izin.ok;
    if (!context.mounted) return _Izin.batal;
    final permanen = status.isPermanentlyDenied || status.isRestricted;
    final pilihan = await showDialog<_Izin>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: K.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.rCard)),
        title: const Text('Izin kamera dibutuhkan'),
        content: const Text(
          'Kamera dipakai untuk memotret bukti transfer (layar m-banking atau struk ATM) supaya Ibu Kos bisa memeriksanya. '
          'Kamu tetap bisa memilih foto dari galeri.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, _Izin.galeri), child: const Text('Pilih dari galeri')),
          if (permanen)
            TextButton(
              onPressed: () async {
                await openAppSettings();
                if (ctx.mounted) Navigator.pop(ctx, _Izin.batal);
              },
              child: const Text('Buka pengaturan izin'),
            ),
        ],
      ),
    );
    return pilihan ?? _Izin.batal;
  }

  static Future<Uint8List?> _ambil(BuildContext context, ImageSource src) async {
    while (true) {
      final file = await _picker.pickImage(source: src, maxWidth: 1080, imageQuality: 70);
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      if (bytes.length <= batasFotoByte) return bytes;
      if (!context.mounted) return null;
      final ulang = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Foto terlalu besar'),
          content: Text(
            'Ukuran foto ${(bytes.length / 1024).round()} KB, maksimal ${batasFotoByte ~/ 1024} KB. '
            'Coba foto ulang dari jarak lebih dekat atau pilih tangkapan layar.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Foto ulang')),
          ],
        ),
      );
      if (ulang != true || !context.mounted) return null;
    }
  }
}

enum _Izin { ok, galeri, batal }
