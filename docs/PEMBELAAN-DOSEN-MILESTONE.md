# Bahan Pembelaan ke Dosen — Milestone Journey & Pemisahan KPSP

**Aplikasi:** LangkahAwal (Flutter) · **Tim:** Kelompok 2 — KH002

Dokumen ini merangkum jawaban atas 5 catatan evaluasi dosen, beserta lokasi kodenya, supaya setiap jawaban bisa ditunjukkan langsung di aplikasi.

---

## 1. Ringkasan tindak lanjut

| No | Catatan dosen | Yang dikerjakan | Tempat di aplikasi |
|---|---|---|---|
| 1 | Menu Milestone harus menjelaskan perjalanan perkembangan anak dari umur ke umur | Layar **Perkembangan Anak**: satu balok per usia berisi ilustrasi, kemampuan utama, status KPSP, dan catatan BB/TB | Tab **Milestone** |
| 2 | KPSP tetap ada tetapi di menu sendiri | Kuesioner KPSP pindah ke tab baru | Tab **Skrining** |
| 3 | Bagaimana algoritma melabelkan stunting/normal/obesitas | Z-score terhadap tabel acuan (bagian 3) | Tab **Catatan** → hasil evaluasi |
| 4 | Dari mana standar stunting/normal/obesitas | WHO Child Growth Standards 2006 dan Permenkes No. 2 Tahun 2020 (bagian 4) | — |
| 5 | Anak Normal tidak boleh punya makanan yang dibatasi | Daftar "Hindari/Batasi" dikosongkan di 4 cabang Normal | Tab **Catatan** → hasil evaluasi |

---

## 2. Layar Milestone (catatan no. 1 dan 2)

### Apa yang ditampilkan

Setiap usia standar KPSP punya satu balok:

- **Ilustrasi** kemampuan utama usia itu (tengkurap, duduk, merangkak, berdiri, berjalan, menendang bola, naik tangga, sepeda roda tiga, berdiri satu kaki, menggambar, melompat).
- **Kemampuan utama** dan kalimat penjelasan, misalnya "Anak Anda sudah bisa merangkak."
- **Status KPSP** terbaru usia itu (Sesuai / Meragukan / Penyimpangan) dengan skor, atau "Belum diskrining".
- **Catatan fisik** (BB, TB, LK) yang diukur pada rentang usia itu.
- **Tips stimulasi** bila ada indikator yang belum tercapai.
- **Indikator KPSP** lengkap usia itu, bisa dibuka per balok.

Di bagian bawah ada **Jalur Perkembangan**: ringkasan 14 titik usia dengan penanda usia anak sekarang.

### Pertanyaan yang mungkin muncul

**Kenapa balok tidak per bulan (1, 2, 3, …)?**
Karena standar KPSP Kemenkes hanya punya formulir untuk usia 3, 6, 9, 12, 15, 18, 21, 24, 30, 36, 42, 48, 54, dan 60 bulan. Membuat indikator untuk bulan di antaranya berarti mengarang standar. Catatan sebelum 3 bulan tetap tampil di balok **"0–3 bulan (pertumbuhan)"**, tanpa status KPSP.

**Dari mana kalimat "Anak Anda sudah bisa …"?**
Dari jawaban orang tua pada skrining KPSP. Setiap usia punya satu indikator yang dipilih sebagai kemampuan utama. Bila indikator itu dijawab **Ya**, kalimatnya "sudah bisa". Bila **Tidak**, kalimatnya "belum terlihat" dan tips stimulasi ditampilkan. Bila usia itu belum diskrining, kalimatnya "Umumnya di usia ini anak mulai …".

**Apakah teks indikator diubah?**
Tidak. Daftar indikator di setiap balok menampilkan teks soal KPSP apa adanya. Yang diringkas hanya judul kemampuan utama.

**Kenapa ilustrasinya sederhana?**
Ilustrasi digambar dengan kode (`CustomPainter`), bukan file gambar, sehingga tidak ada aset berlisensi dan ukuran aplikasi tidak bertambah.

**Kenapa usia 66 dan 72 bulan hilang dari riwayat?**
Dua usia itu bukan usia standar KPSP dan tidak punya soal di aplikasi. Sekarang semua layar memakai satu sumber usia, `AppConstants.kpspAgeMonths`.

### Lokasi kode

| Bagian | File |
|---|---|
| Penyusunan data per usia | `lib/features/milestone/data/milestone_journey_data.dart` (`buildJourney`, `abilityOf`) |
| Layar | `lib/features/milestone/presentation/screens/milestone_journey_screen.dart` |
| Balok usia | `lib/features/milestone/presentation/widgets/journey_age_card.dart` |
| Ilustrasi | `lib/features/milestone/presentation/widgets/journey_illustration.dart` |
| Jalur perkembangan | `lib/features/milestone/presentation/widgets/journey_path.dart` |
| Route dan 5 tab | `lib/core/routing/app_router.dart` |

---

## 3. Algoritma pelabelan (catatan no. 3)

File: `lib/features/tracking/domain/services/growth_evaluation_service.dart`

Metode yang dipakai adalah **Z-score**, yaitu seberapa jauh ukuran anak dari nilai tengah anak seusianya:

```text
z = (nilai anak − median seusia) / simpangan baku (SD)
```

### Tinggi badan menurut umur (TB/U)

| Z-score | Label |
|---|---|
| z < −3 | Sangat Pendek (severely stunted) |
| −3 ≤ z < −2 | Pendek (stunted) |
| z > +3 | Tinggi |
| selain itu | Normal |

### Berat badan menurut umur (BB/U)

| Z-score | Label |
|---|---|
| z < −3 | Gizi Buruk |
| −3 ≤ z < −2 | Gizi Kurang |
| +2 < z ≤ +3 | Risiko Berat Badan Lebih |
| z > +3 | Obesitas |
| selain itu | Normal |

### Tingkat peringatan

| Warna | Kondisi |
|---|---|
| Merah | Sangat pendek, gizi buruk, atau obesitas |
| Kuning | Pendek, gizi kurang, atau risiko berat badan lebih |
| Hijau | Normal |

### Contoh hitung

Anak laki-laki 12 bulan, tinggi 70 cm. Di tabel acuan aplikasi, median tinggi usia itu 75,7 cm dan SD 2,54 cm:

```text
z = (70 − 75,7) / 2,54 = −2,24  →  −3 ≤ z < −2  →  Pendek (stunted)
```

---

## 4. Sumber standar (catatan no. 4)

- **Pertumbuhan fisik:** WHO Child Growth Standards (2006) dan Permenkes RI No. 2 Tahun 2020 tentang Standar Antropometri Anak.
- **Perkembangan:** KPSP dari pedoman SDIDTK Kemenkes RI, 9–10 indikator per kelompok usia, 3–60 bulan.

Di kode, standar fisik disimpan sebagai tabel median dan SD per bulan, terpisah untuk laki-laki (`_boysTable`) dan perempuan (`_girlsTable`). Usia yang tidak ada di tabel dihitung dengan **interpolasi linear** (`_interpolate`).

### Batasan yang perlu disampaikan terus terang

1. Implementasi ini memakai **median + SD**, versi ringkas dari standar WHO. WHO sendiri memakai metode **LMS (Box-Cox)**. Jadi hasilnya pendekatan, bukan LMS penuh. Jalur peningkatannya: simpan nilai L, M, S per bulan lalu hitung dengan rumus LMS.
2. Label obesitas ditentukan dari **BB/U**. Standar Kemenkes menilai gizi lebih dan obesitas dari BB/TB atau IMT/U. Ini penyederhanaan yang bisa diperbaiki pada tahap berikutnya.
3. Status KPSP dihitung dari proporsi jawaban "Ya": ≥ 90% Sesuai, ≥ 70% Meragukan, di bawah itu Penyimpangan. Untuk formulir 10 soal ini sama dengan aturan KPSP (9–10 Sesuai, 7–8 Meragukan, ≤ 6 Penyimpangan).
4. Aplikasi ini alat bantu skrining untuk orang tua, bukan pengganti pemeriksaan tenaga kesehatan.

---

## 5. Poin 5 — anak Normal tanpa pantangan

- Untuk anak berlabel **Normal**, daftar makanan yang dihindari kosong (`foodsAvoid: const []`) di 4 cabang usia: 0–5 bulan, 6–11 bulan, 1–2 tahun, dan 2–5 tahun.
- **Tips positif** (`foodRecommendations`) tetap ditampilkan.
- Bagian "Hindari/Batasi" otomatis tidak dirender bila daftarnya kosong (`growth_evaluation_sheet.dart`).
- Tabel acuan, rumus z-score, ambang klasifikasi, dan rekomendasi untuk stunting, gizi kurang, dan obesitas **tidak berubah**.

---

## 6. Checklist QA

Kolom "Otomatis" berarti dijaga oleh `flutter test`. Sisanya dicek manual di perangkat.

### Navigasi

| Cek | Otomatis |
|---|---|
| Bottom nav punya 5 tab: Beranda, Milestone, Skrining, Catatan, Grafik | Ya |
| Tab Milestone membuka journey, bukan kuesioner | Ya |
| Tab Skrining membuka kuesioner KPSP | Ya |
| Riwayat skrining terbuka dari layar KPSP | Ya |
| Tombol kembali kembali ke layar asal | Manual |

### Journey

| Cek | Otomatis |
|---|---|
| Usia yang tampil hanya 3, 6, 9, 12, 15, 18, 21, 24, 30, 36, 42, 48, 54, 60 | Ya |
| Tidak ada 66/72 | Ya |
| Catatan BB/TB muncul di titik usia yang benar | Ya |
| Catatan < 3 bulan tampil di pita "0–3 bulan (pertumbuhan)" tanpa status KPSP | Ya |
| Status KPSP per usia benar (hasil terbaru menang) | Ya |
| Anak tanpa catatan → empty state ramah | Ya |
| Saat animasi sistem dimatikan, layar tampil penuh tanpa error | Ya |
| Animasi terlihat halus di perangkat | Manual |

### Gizi

| Cek | Otomatis |
|---|---|
| Anak Normal → tidak ada daftar "Hindari/Batasi" | Ya |
| Anak Normal → tips positif tetap tampil | Ya |
| Stunting/obesitas → rekomendasi tetap seperti sebelumnya | Ya |

### Teknis

| Cek | Cara |
|---|---|
| `flutter analyze` 0 issue | Jalankan perintah |
| `flutter test` semua lulus | Jalankan perintah |
| Tidak ada dependency baru di `pubspec.yaml` | `git diff pubspec.yaml` kosong |
| Tidak ada aset gambar baru | `git status` tidak memuat file gambar |
| Skema Firestore tidak berubah | Tidak ada perubahan di folder `data/models` dan `data/repositories` |

---

## 7. Cara demo cepat

Tanpa login dan tanpa Firestore, dengan data contoh:

```bash
flutter run -t lib/main_journey_preview.dart -d chrome
```

Data contoh: anak laki-laki 30 bulan dengan catatan sejak lahir. Skrining usia 9 bulan sengaja dibuat "Meragukan" (belum merangkak) supaya tips stimulasi terlihat.
