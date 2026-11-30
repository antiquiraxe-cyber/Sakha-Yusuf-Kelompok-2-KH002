# LangkahAwal

LangkahAwal adalah aplikasi Flutter karya **Kelompok 2, kelas KH002**, untuk mata kuliah Pemrograman Mobile. Orang tua dapat mencatat pertumbuhan beberapa anak, mengisi Kuesioner Pra Skrining Perkembangan (KPSP), dan melihat riwayat masing-masing anak dari waktu ke waktu.

## Mencoba demo

Cara tercepat mengenal aplikasi ini adalah membuka **Milestone Journey** di Chrome. Demo memakai profil anak, catatan pengukuran, dan hasil skrining contoh sehingga bisa langsung dicoba tanpa akun atau koneksi ke Firebase.

Gunakan Flutter dengan Dart 3.13.3 atau versi 3.x yang lebih baru. Proyek ini diuji dengan Flutter 3.47.4 dan Dart 3.13.3.

```sh
git clone https://github.com/antiquiraxe-cyber/Sakha-Yusuf-Kelompok-2-KH002.git
cd Sakha-Yusuf-Kelompok-2-KH002
flutter pub get
flutter run -d chrome -t lib/main_journey_preview.dart
```

Di layar **Perkembangan Anak**, pilih **Lihat jalur usia** untuk melihat progres dari 3 hingga 60 bulan. Buka **Lihat 10 indikator KPSP** pada kartu usia untuk membaca butir skrining. Untuk mengisi kuesioner atau menyimpan pengukuran sendiri, jalankan aplikasi lengkap.

## Menjalankan aplikasi lengkap

Konfigurasi Firebase untuk Android dan web sudah disertakan di repo. Dari direktori yang berisi `pubspec.yaml`, jalankan aplikasi di Chrome dengan perintah berikut.

```sh
flutter run -d chrome
```

Untuk Android, aktifkan emulator atau hubungkan ponsel dengan USB debugging. Jalankan `flutter devices`, lalu gunakan `flutter run -d <id-perangkat>` dengan ID yang ditampilkan.

Daftar atau masuk menggunakan email dan kata sandi, lalu tambahkan profil anak di **Beranda**. Jika ada beberapa profil, pilih nama anak sebelum mencatat pengukuran atau memulai skrining.

| Tab | Yang bisa dilakukan |
| --- | --- |
| **Beranda** | Memilih profil anak dan melihat ringkasan pengukuran serta pengingat evaluasi. |
| **Milestone** | Menelusuri kartu usia berisi catatan fisik, kemampuan perkembangan, dan hasil skrining terbaru pada usia tersebut. |
| **Skrining** | Mengisi KPSP sesuai usia anak, melihat riwayat hasil, dan mengisi ulang bila diperlukan. |
| **Catatan** | Mencatat berat badan, tinggi badan, dan lingkar kepala serta melihat evaluasi pertumbuhan. |
| **Grafik** | Melihat perubahan pengukuran fisik dan skor KPSP dari waktu ke waktu. |

## Mengembangkan dan menguji

Aplikasi menggunakan Riverpod untuk mengelola state, GoRouter untuk navigasi, Firebase Authentication untuk akun, dan Cloud Firestore untuk menyimpan data. Kode di [lib/features](lib/features) dikelompokkan berdasarkan fitur akun, profil anak, milestone, dan pencatatan pertumbuhan.

```sh
flutter analyze
flutter test
```

Untuk menguji perubahan pada layar Journey saja, jalankan `flutter test test/milestone_journey_test.dart`. Skenarionya mencakup anak tanpa riwayat, pengelompokan catatan per usia, dan navigasi ke skrining.

Penjelasan desain Journey, perhitungan evaluasi pertumbuhan, serta rujukan yang dipakai tim tersedia di [dokumentasi Milestone dan KPSP](docs/PEMBELAAN-DOSEN-MILESTONE.md).
