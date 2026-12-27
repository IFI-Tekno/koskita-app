# KosKita – Aplikasi Mobile (Flutter + Firebase)

Implementasi dokumen rancangan *KosKita, Aplikasi Mobile Pengelolaan Tagihan dan Pembayaran Kos*
(Pemrograman Mobile ST407, Kelompok 2). Tampilan mengikuti prototype HTML (warna, font Plus Jakarta Sans yang dibundel di `assets/fonts`,
kartu, transisi 220 ms geser 18 px); fitur dan alur mengikuti dokumen rancangan.

## Yang dibutuhkan

- Flutter **stable terbaru** (diuji dengan Flutter 3.50.4 / Dart 3.14.4). Cek: `flutter --version`, perbarui: `flutter upgrade`.
- Android Studio + Android SDK (platform 37), HP Android untuk uji kamera.
- Akun Google untuk Firebase (paket gratis **Spark**, tanpa kartu kredit).
- Node.js (untuk Firebase CLI).

## Langkah menjalankan (sekali saja)

### 1. Buat folder Android
```bash
cd koskita_app
flutter create . --platforms=android --org id.ac.amikom --project-name koskita
dart run tool/setup_android.dart
flutter pub get
```
`setup_android.dart` menambahkan izin kamera & notifikasi, receiver pengingat, minSdk 23, desugaring,
dan versi Android Gradle Plugin yang dibutuhkan `flutter_local_notifications`.

### 2. Buat project Firebase
1. Buka https://console.firebase.google.com → **Add project** → nama `koskita` (Analytics boleh dimatikan).
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable.**
   (Nomor WhatsApp diubah otomatis menjadi email internal `62812...@koskita.app`; penyewa tetap mengetik nomor WA.)
3. **Build → Firestore Database → Create database** → lokasi `asia-southeast2 (Jakarta)` → mode *production*.

### 3. Hubungkan aplikasi ke Firebase
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=<id-project-firebase-mu> --platforms=android
```
Perintah terakhir menimpa `lib/firebase_options.dart` dan membuat `android/app/google-services.json`.

### 4. Pasang aturan keamanan Firestore
```bash
firebase init firestore      # pilih project yang sama, pakai file firestore.rules yang sudah ada (jangan ditimpa)
firebase deploy --only firestore:rules
```
Atau salin isi `firestore.rules` ke **Firestore → Rules** di console lalu **Publish**.

### 5. Jalankan
```bash
flutter run            # HP Android tersambung (USB debugging aktif)
flutter test           # unit test logika denda, kode gabung, nomor WA, dll.
```

Status pengecekan: `flutter analyze` bersih (0 masalah), 10 unit test lulus, seluruh kode berhasil di-compile,
dan `tool/setup_android.dart` sudah diuji pada template Android Flutter 3.50.4.

### Tangkapan layar dengan data contoh
```bash
flutter test tool/screenshots/screens_test.dart --update-goldens
```
Hasilnya di `tool/screenshots/out/` (Beranda, Metode Bayar, Unggah Bukti, dll.), bisa dipakai untuk laporan.

## Cara mencoba alur lengkap (2 HP / 1 HP + emulator)

1. **Pemilik**: Daftar → pilih *Pemilik kos* → isi data kos, aturan denda, rekening → atur kelompok kamar →
   catat **kode gabung** (bisa dibagikan lewat WhatsApp).
2. **Penyewa**: Daftar → pilih *Penyewa* → masukkan kode gabung (6 kotak) → isi data diri → info kamar → Beranda.
   Tagihan bulan ini terbit otomatis.
3. Penyewa: **Bayar Sekarang → Unggah bukti transfer → Pilih foto → Ambil foto** (kamera) → Kirim bukti.
4. Pemilik: Beranda → *Pembayaran perlu dicek* → buka bukti → centang **2 poin pencocokan** → *Terima, tandai lunas*
   (atau *Tolak bukti* dengan alasan). Status di HP penyewa langsung berubah, kuitansi PDF bisa dibagikan.

## Pemetaan ke dokumen rancangan

| Dokumen | File |
|---|---|
| Fungsi 1 – Masuk & daftar dengan pilihan peran | `lib/auth/auth_screen.dart`, `lib/main.dart` (`RootGate`) |
| Fungsi 2 – Kos, kamar, tarif, kode gabung | `lib/pemilik/setup.dart`, `lib/pemilik/kamar.dart` |
| Fungsi 3 – Gabung dengan kode (6 kotak) | `lib/penyewa/gabung.dart` |
| Fungsi 4 – Tagihan terpadu + indikator 4 tahap | `lib/penyewa/beranda.dart`, `lib/penyewa/tagihan.dart`, `StatusStepper` |
| Fungsi 5 – Bayar & unggah bukti (kamera) | `lib/penyewa/bayar.dart`, `lib/core/photo.dart` |
| Fungsi 6 – Konfirmasi pemilik (2 centang) | `lib/pemilik/tagihan.dart` (`CekBukti`, `TolakBukti`) |
| Fungsi 7 – Riwayat & kuitansi digital (PDF) | `lib/penyewa/riwayat.dart`, `lib/common/kuitansi.dart`, `lib/core/receipt.dart` |
| Tambahan – Pengingat jatuh tempo | `lib/core/reminders.dart`, `NotifPenyewa` |
| Tambahan – QRIS/VA mode simulasi | `BayarDigital` |
| Tambahan – Chat & keluhan (+ lampiran foto) | `lib/common/chat.dart` |
| Tambahan – Keringanan, pindah kamar, paket wifi | `lib/penyewa/pengajuan.dart`, `lib/penyewa/kos_saya.dart`, `lib/pemilik/pengajuan.dart` |
| 2.5 – Penyimpanan data | `lib/core/repo.dart`, `lib/core/models.dart`, `firestore.rules` |
| Rumus denda | `lib/core/logic.dart` → `hitungDenda`, diuji di `test/logic_test.dart` |

### Struktur data Firestore

| Koleksi | Isi |
|---|---|
| `users/{uid}` | nama, wa, peran, kampus, kosId, kamarId, ownerId, foto (Blob) |
| `kos/{kosId}` | nama, alamat, namaPemilik, tanggalJatuhTempo, masaTenggang, dendaPerHari, rekening, paketWifi |
| `kamar/{kamarId}` | nomor, lantai, sewa, air, wifiMbps, wifiHarga, fasilitas, kode, tenantId, tenantNama |
| `kodeGabung/{kode}` | kosId, kamarId, ownerId (dibaca per kode, tidak bisa didaftar) |
| `tagihan/{kamarId_yyyy-MM}` | rincian biaya, jatuhTempo, masaTenggang, dendaPerHari, status, paymentId |
| `pembayaran/{id}` | metode, jumlah, denda, foto bukti (Blob ≤ 900 KB), status, alasan, noKuitansi |
| `pengajuan/{id}` | jenis (keringanan/pindah/wifi), detail, status |
| `chat/{kosId_tenantId}/pesan/{id}` | teks, keluhan, lampiran |

Denda tidak disimpan; dihitung saat dibaca: `maks(0, hari terlambat − masa tenggang) × denda per hari`.

## Catatan

- Lupa kata sandi tidak tersedia: akun memakai nomor WA, sedangkan reset kata sandi Firebase dikirim lewat email.
- Kamera diuji di HP sungguhan (kamera emulator hanya simulasi).
- Foto disimpan di Firestore karena Cloud Storage for Firebase butuh paket Blaze.


## Pembaruan tampilan (intro, ilustrasi, diagram)

Setelah menarik versi terbaru:

```
flutter pub get
dart run tool/setup_android.dart   # sekali lagi, untuk layar pembuka (splash) hijau
flutter run
```

Intro hanya tampil sekali. Untuk melihatnya lagi, hapus data aplikasi KosKita di pengaturan HP (atau uninstal lalu pasang ulang).


## Mencoba di Chrome

```
flutter create . --platforms=web --project-name koskita
dart pub global run flutterfire_cli:flutterfire configure --project=koskita-app-d96c0 --platforms=android,web
flutter run -d chrome
```

Di browser, pengingat notifikasi tidak aktif dan tombol kamera membuka pemilih file. Tekan F12 lalu Ctrl+Shift+M untuk tampilan ukuran HP.
