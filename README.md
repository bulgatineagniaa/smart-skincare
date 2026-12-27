# Smart Skincare

Aplikasi perawatan kulit berbasis **Flutter** untuk mengecek kandungan skincare (tulis langsung, foto kamera, atau unggah galeri), memeriksa kecocokan kombinasi bahan (**Mix Checker**), mengatur jadwal rutinitas harian, serta memantau cuaca & indeks UV secara real-time.

## Unduh Aplikasi (APK)

Versi rilis Android terbaru (`app-release.apk`, 88.92 MB) dapat diunduh langsung melalui halaman **Releases**:

- [Unduh Smart Skincare v1.0.0](https://github.com/bulgatineagniaa/smart-skincare/releases)

### Cara Install di Android
1. Unduh file **`app-release.apk`** pada bagian **Assets** di halaman Releases.
2. Buka file APK yang sudah diunduh di perangkat Android.
3. Aktifkan izin **Install unknown apps** jika diminta oleh sistem.
4. Selesaikan proses instalasi dan jalankan aplikasi.

---

## Fitur Utama

- **Cek Kandungan Skincare:** Mengecek daftar kandungan (*ingredients*) produk melalui tiga pilihan input:
  - **Tulis langsung** (input teks manual)
  - **Foto langsung menggunakan kamera** (pemindaian teks/OCR)
  - **Unggah foto dari galeri** (pemindaian teks/OCR)
- **Mix Checker:** Memeriksa kecocokan kombinasi kandungan skincare sebelum digunakan bersamaan.
- **Onboarding & Pemilihan Jenis Kulit:** Alur pengenalan awal dengan pilihan profil jenis kulit (`Normal`, `Dry`, `Oily`, `Combination`, `Sensitive`, `Acne`).
- **Autentikasi & Profil Pengguna:** Registrasi, login, pengelolaan data pengguna, serta unggah/kelola avatar melalui Supabase.
- **Jadwal & Pengingat Rutinitas (CRUD):** Tambah, lihat, ubah, dan hapus jadwal rutinitas skincare lengkap dengan notifikasi pengingat.
- **Cuaca & Indeks UV Real-Time:** Pemantauan kondisi cuaca dan indeks UV menggunakan **Open-Meteo API**.

---

## Teknologi yang Digunakan

- **Framework:** Flutter `3.47.5` (Dart)
- **Backend & Database:** Supabase (Auth, Database, Storage)
- **Cuaca & Indeks UV:** Open-Meteo API
- **Fitur Perangkat:** Notifikasi lokal, kamera/galeri, & OCR (pemindaian teks)

---

## Struktur Proyek

```text
smart_skincare/
├── assets/
│   └── images/                           # Aset onboarding & ilustrasi jenis kulit
├── lib/
│   ├── main.dart                         # Entry point aplikasi
│   ├── models/
│   │   ├── catalog_models.dart           # Model data referensi aplikasi
│   │   ├── routine_models.dart           # Model data rutinitas & pengingat
│   │   ├── user_model.dart               # Model data pengguna
│   │   └── uv_weather_model.dart         # Model data cuaca & indeks UV
│   ├── screens/
│   │   ├── auth_screens.dart             # Halaman autentikasi (login/register)
│   │   ├── feature_screens.dart          # Halaman fitur utama aplikasi
│   │   ├── main_navigation.dart          # Navigasi utama
│   │   ├── onboarding_flow.dart          # Alur onboarding pengguna
│   │   └── schedule_reminder_screens.dart # Halaman jadwal & pengingat
│   └── services/
│       ├── auth_service.dart             # Layanan autentikasi Supabase
│       ├── avatar_service.dart           # Layanan pengelolaan avatar
│       ├── catalog_service.dart          # Layanan data referensi aplikasi
│       ├── notification_service.dart     # Layanan notifikasi pengingat
│       ├── routine_service.dart          # Layanan CRUD rutinitas
│       └── uv_weather_service.dart       # Layanan API Open-Meteo
├── android/                              # Konfigurasi build Android
├── ios/                                  # Konfigurasi build iOS
├── web/                                  # Konfigurasi build Web
├── windows/                              # Konfigurasi build Windows
├── pubspec.yaml                          # Daftar dependensi & aset Flutter
└── .gitignore                            # Mengecualikan .env & build/
```

---

## Menjalankan Proyek Secara Lokal

### Prasyarat
- Flutter SDK `3.47.5` (atau versi kompatibel)
- Akun & proyek **Supabase** aktif
- Perangkat fisik Android atau emulator

### Langkah Instalasi

1. **Clone repositori**
   ```bash
   git clone [https://github.com/bulgatineagniaa/smart-skincare.git](https://github.com/bulgatineagniaa/smart-skincare.git)
   cd smart-skincare
   ```

2. **Install dependensi**
   ```bash
   flutter pub get
   ```

3. **Buat file `.env` di root proyek**

   File `.env` sengaja tidak disertakan di repositori demi keamanan (sudah masuk `.gitignore`). Buat file `.env` di folder utama proyek dan sesuaikan nama variabel dengan konfigurasi di kode (`lib/`):

   ```env
   # Contoh — sesuaikan nama key dengan yang dibaca aplikasi di lib/
   SUPABASE_URL=your_supabase_project_url
   SUPABASE_ANON_KEY=your_supabase_anon_key
   ```

4. **Jalankan aplikasi**
   ```bash
   flutter run
   ```

5. **Build APK Release (opsional)**
   ```bash
   flutter build apk --release
   ```
   Hasil build akan berada di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Catatan Keamanan

- File **`.env`** dan folder **`build/`** diabaikan oleh `.gitignore` sehingga kredensial tidak ikut terunggah ke repositori publik.
- File installer Android didistribusikan melalui tab **GitHub Releases**, bukan disimpan di dalam branch kode sumber.

---

## Anggota Kelompok

- **Bulgatine Agnia** — [@bulgatineagniaa](https://github.com/bulgatineagniaa)
- **Syifa Aulia Khairunnisa**
- **Azlin Mutia**
