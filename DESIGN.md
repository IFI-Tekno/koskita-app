# KosKita - Design direction

Sumber: file Figma KosKita (hi-fi) + laporan UTS IMK. Dokumen ini ditulis ulang sebagai acuan kerja prototipe, bukan aturan baru.

## Identitas

- Produk: KosKita, aplikasi pengelola kos untuk penyewa dan pemilik kos di Yogyakarta.
- Suasana: nyaman seperti rumah kos, tenang, bukan startup teknologi.
- Reading: aplikasi utilitas mobile untuk penyewa kos dan Ibu Kos, bahasa visual domestik-warm, dial **ENERGY 1 / RHYTHM 1 / MOTION 1**.

## Warna (dari frame Color Palette di Figma)

| Peran | Hex | Alasan |
|---|---|---|
| Aksen | `#1F5E4A` | hijau tua, melekat ke uang dan transaksi berhasil; tombol utama, tab aktif |
| Sekunder | `#2F4858` | biru tua untuk informasi pendukung, tautan, fokus |
| Latar | `#F8F9F4` | netral hangat, nyaman seperti di kos |
| Kartu | `#FFFFFF` | bidang tagihan dan formulir |
| Garis | `#E5E2D8` | pemisah, bukan dekorasi |
| Teks | `#1C1C1A` | teks utama |
| Teks kedua | `#6E6E6E` | keterangan |
| Lunas | `#2A7038` di `#E4EFE5` | status sukses |
| Menunggu | `#8A5A00` di `#F5ECD9` | status menunggu |
| Terlambat / Ditolak | `#B3261E` di `#F6E3E1` | status gagal |

Semua status selalu berlabel teks, bukan warna saja.

## Tipografi

- Plus Jakarta Sans (Tokotype), 400 untuk isi, 600/700 untuk judul dan tombol, 700 untuk nominal besar.
- Nominal uang memakai `font-variant-numeric: tabular-nums` supaya rata di daftar.

## Bentuk dan spasi

- Radius: kartu 18, kontrol 12, input 12, badge status 999 (hanya badge).
- Spasi dasar 4/8/12/16/24. Padding layar 16.
- Kartu dipakai karena tiap kartu adalah satu objek nyata (tagihan, kamar, pengajuan), bukan pengisi template.
- Bayangan hanya pada bingkai perangkat (memisahkan ponsel dari kanvas). Isi aplikasi memakai garis, bukan bayangan.

## Motif identitas (aplikasi Flutter)

- Label gantungan kunci kamar: nomor kamar ditulis di label krem (`#FBF6EA`, garis `#D3C8AE`) dengan lubang ring di kiri. Muncul di setiap tempat yang menyebut satu kamar (beranda, info kamar, kos saya, daftar kamar, kode gabung, daftar tagihan pemilik).
- Krem dipilih supaya tidak tertukar dengan kuning status Menunggu.

## Formulir

- Kolom isian langsung di latar, dikelompokkan dengan judul bagian dan garis tipis, bukan kartu di dalam kartu.
- Placeholder menjelaskan isinya ("Nama sesuai KTP"), bukan contoh data palsu.
- Tombol utama yang belum aktif memakai abu netral, bukan hijau pucat.

## Ilustrasi, intro, dan diagram (aplikasi Flutter)

- Ilustrasi orisinal di `assets/ilustrasi/` (SVG), palet sama dengan aplikasi ditambah terakota atap `#C9785A` dan kuning koin `#E9C46A` khusus ilustrasi. Tokoh: anak kos (penyewa) dan Ibu Kos bersanggul.
- Dipakai di: intro 3 layar (sekali tampil), kartu peran Daftar, pilihan metode bayar, layar Lunas, lembar "Bukti terkirim", Pengajuan terkirim, dan semua empty state.
- Diagram selalu menjawab satu pertanyaan yang tertulis di judulnya: donut status sewa bulan ini, batang uang sewa masuk 6 bulan, strip ketepatan bayar penyewa, tabel rekap per bulan dan per kamar. Angka dihitung dari data Firestore, tanpa angka contoh.

## Ikon

- Lucide, garis 2 px, 24 px, mengikuti tagihan/kos/uang (rumah, kuitansi, jam, chat, dompet, kunci, tetes air, wifi).

## Gerak

- Tenang: transisi 120 sampai 180 ms hanya untuk umpan balik tekan dan buka-tutup dialog. Menghormati `prefers-reduced-motion`.

## Pemetaan layar

- Data prototipe (nama, nominal, kamar, tanggal) diambil dari teks wireframe dan laporan. Semua angka adalah data contoh dari desain, bukan klaim nyata.
