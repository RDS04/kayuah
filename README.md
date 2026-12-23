# Kayuh — Aplikasi Perekam Rute dari Padang (Flutter / Dart)

Kayuh adalah aplikasi perekam rute versimu sendiri, dibuat dengan
Dart/Flutter dan dirancang **offline-first**. Versi 1.1.0 ini sudah
diselaraskan dengan pratinjau UI/UX terbaru: logo belah ketupat rambu
jalan, warna natural oranye rambu/aspal/hijau hutan, latar terang
**Pagi cerah** dengan kisi peta dan gambar sepeda samar, serta
**Mode senja** yang redup lembut.

## Yang berubah pada pembaruan ini

- Splash loading ban sepeda berputar, logo KAYUH PADANG, progres, dan
  status berganti-ganti. Ketuk untuk melewati.
- Lima mode: **Sepeda, Lari, Jalan, Motor, Mobil** dengan piktogram
  rambu belah ketupat yang digambar khusus, bukan emoji. Pilihan di
  Beranda dan Rekam tersambung.
- Motor/mobil menampilkan estimasi BBM liter; perjalanan kendaraan
  tidak mengisi target gerak mingguan.
- Beranda memiliki kartu Statistik cincin kalori/langkah/jam aktif,
  deretan Senin–Minggu, hari masa depan kosong berarsir, kartu Rencana
  berat, cuaca Padang, live tracking, target gerak, dan aktivitas
  terakhir.
- Klik cincin kalori/langkah/jam aktif membuka **Target & Berat Badan**:
  target kalori per hari/minggu, langkah, waktu aktif, berat sekarang,
  berat target, perkiraan turun kg/minggu dan kg/bulan, peringatan
  target terlalu agresif, serta panduan durasi sepeda/jalan/lari.
- Cuaca Padang memakai **Open-Meteo** tanpa API key: suhu, peluang
  hujan, angin, kelembapan, UV, prakiraan per jam, dan saran
  berangkat/tunda sesuai mode. Cuaca membutuhkan internet.
- Live tracking keselamatan: penerima keluarga, durasi, kode
  `KAYUH-XXXX`, salin/bagikan kode, dan tampilan keluarga berisi peta,
  status, jarak, kecepatan, serta baterai HP. **Posisi langsung ke HP
  keluarga membutuhkan internet dan backend/relay yang belum termasuk.**
- Rekam memakai peta asli CARTO/OpenStreetMap, garis rute oranye,
  kartu petunjuk, badge GPS, tombol pusatkan posisi, statistik
  lengkap, Lap/Tandai, jeda/lanjut, dan selesai.
- **Auto-pause**: berhenti beberapa detik membuat waktu dan jarak
  berhenti; bergerak lagi membuat perekaman lanjut sendiri. Total
  waktu berhenti tampil di ringkasan dan Detail.
- **Suara pemandu** bahasa Indonesia setiap 500 m, 1 km, atau 2 km,
  lengkap dengan tombol tes dan gelembung pengumuman.
- Riwayat memakai dropdown kategori, bukan chip: Semua, Sepeda, Lari,
  Jalan, Motor, Mobil, dan Dari alat ESP32, lengkap ikon, deskripsi,
  jumlah, dan centang kategori aktif.
- Detail aktivitas: peta rute, penanda mulai/selesai dan kilometer,
  putar ulang rute, statistik, foto aktivitas dari galeri/foto contoh,
  grafik elevasi, split per kilometer, dan tombol Bagikan.
- Studio Bagikan berisi **9 template**: Transparan Putih, Transparan
  Aspal, Story Transparan 9:16, Kertas Peta, Rambu Oranye, Aspal
  Malam, Hijau Hutan, Minimal Lebar, dan Foto Aktivitas. Template
  transparan diekspor sebagai PNG yang benar-benar transparan.
- Peta Offline memiliki bar penyimpanan, Area tersimpan, pencarian
  15 lokasi Sumatera Barat, chip populer, pratinjau area, pilihan
  Hemat/Standar/Detail, progres unduhan simulasi, dan rekomendasi.
- Profil memiliki rekor pribadi per mode, grafik jarak per bulan dan
  per tahun yang bisa diketuk, BLE ESP32-S3, dan pengaturan lengkap.
- Database SQLite naik ke versi 2 dengan migrasi aman: kolom
  `stoppedSeconds`, `photoPath`, dan `source` ditambahkan tanpa
  menghapus aktivitas lama.

## Struktur folder

```text
kayuh/
├── .gitignore
├── .metadata
├── pubspec.yaml
├── analysis_options.yaml
├── android-permissions.xml.txt
├── README.md
├── android/
│   ├── build.gradle
│   ├── settings.gradle
│   ├── gradle.properties
│   ├── gradle/wrapper/gradle-wrapper.properties
│   └── app/
│       ├── build.gradle
│       └── src/
│           ├── debug/AndroidManifest.xml
│           ├── profile/AndroidManifest.xml
│           └── main/
│               ├── AndroidManifest.xml
│               ├── kotlin/com/kayuh/kayuh/MainActivity.kt
│               └── res/...
├── ios/
│   └── Runner/
│       ├── AppDelegate.swift
│       ├── Info.plist
│       └── Runner-Bridging-Header.h
├── test/
│   └── widget_test.dart
├── scripts/
│   └── setup_flutter.ps1
└── lib/
    ├── kayuh.dart
    ├── main.dart
    ├── theme/
    │   └── app_theme.dart
    ├── models/
    │   ├── activity.dart
    │   └── activity_mode.dart
    ├── services/
    │   ├── database_helper.dart
    │   ├── recording_controller.dart
    │   ├── settings_service.dart
    │   ├── weather_service.dart
    │   └── voice_guide_service.dart
    ├── screens/
    │   ├── splash_screen.dart
    │   ├── home_screen.dart
    │   ├── record_screen.dart
    │   ├── history_screen.dart
    │   ├── activity_detail_screen.dart
    │   ├── share_studio_screen.dart
    │   ├── offline_map_screen.dart
    │   ├── live_tracking_screen.dart
    │   └── device_profile_screen.dart
    ├── utils/
    │   └── formatters.dart
    └── widgets/
        ├── kayuh_widgets.dart
        ├── stat_tile.dart
        └── target_weight_sheet.dart
```

## Paket yang dipakai

| Paket | Kegunaan |
|---|---|
| `geolocator` | GPS: posisi, jarak, kecepatan, auto-pause |
| `flutter_map` + `latlong2` | Peta asli CARTO/OpenStreetMap dan garis rute |
| `sqflite` + `path` | Database lokal aktivitas |
| `flutter_blue_plus` | Bluetooth BLE ke ESP32-S3 |
| `shared_preferences` | Pengaturan, target, statistik harian, area offline |
| `http` | Cuaca Open-Meteo |
| `flutter_tts` | Suara pemandu bahasa Indonesia |
| `image_picker` | Foto aktivitas dari galeri |
| `share_plus` | Bagikan PNG dan kode live tracking |
| `path_provider` | Menyimpan PNG hasil ekspor |
| `battery_plus` | Baterai HP di tampilan keluarga |
| `intl` | Dukungan format lokal |
| `cupertino_icons` | Ikon iOS |

## Memakai sebagai library / package Flutter

`lib/kayuh.dart` mengekspor seluruh model, service, tema, utilitas, widget, dan layar Kayuh (`KayuhApp`, `MainShell`, `ActivityModel`, `RecordingController`, dll.).

Untuk memakai `kayuh` dari proyek Flutter lain lewat path lokal:

```yaml
dependencies:
  kayuh:
    path: ../kayuh
```

Lalu impor di kode Dart:

```dart
import 'package:kayuh/kayuh.dart';
```

## Cara menjalankan

1. Pasang Flutter SDK dari https://docs.flutter.dev/get-started/install,
   lalu cek dengan `flutter doctor`.
2. Jalankan skrip setup otomatis di PowerShell (atau jalankan `flutter create --org com.kayuh --project-name kayuh .` secara manual) untuk melengkapi file Gradle/platform tanpa menghapus `lib/` dan `android/app/src/main/AndroidManifest.xml`:

   ```powershell
   .\scripts\setup_flutter.ps1
   ```

3. Jika setup dilakukan manual tanpa skrip, pastikan izin dari `android-permissions.xml.txt` ada di `android/app/src/main/AndroidManifest.xml` sebelum tag `<application>`, lalu jalankan `flutter pub get`.
4. Sambungkan HP Android asli dengan kabel USB dan aktifkan USB
   debugging, lalu jalankan:

   ```text
   flutter run
   ```

   **Pakai HP asli, bukan emulator.** GPS, Bluetooth BLE, suara TTS,
   dan baterai tidak bekerja dengan benar di emulator.

## Peta: CARTO sekarang, Google Maps bila punya API key

Pratinjau web memakai embed Google Maps. Kode Flutter ini sengaja
tetap memakai `flutter_map` dengan tile CARTO/OpenStreetMap supaya
langsung jalan tanpa API key dan tanpa billing.

Bila nanti ingin mengganti ke Google Maps resmi:

1. Buat proyek di Google Cloud Console.
2. Aktifkan **Maps SDK for Android** (dan iOS bila perlu).
3. Aktifkan billing dan buat API key. Batasi key hanya untuk aplikasi
   Kayuh dan Maps SDK yang dipakai.
4. Tambahkan paket `google_maps_flutter` ke `pubspec.yaml`.
5. Masukkan API key ke `AndroidManifest.xml` sebagai meta-data
   `com.google.android.geo.API_KEY`.
6. Ganti widget `FlutterMap` di layar Rekam, Detail, Live Tracking,
   dan Peta Offline dengan `GoogleMap`, lalu pindahkan polyline,
   marker, polygon, dan kamera ke tipe data Google Maps.
7. Periksa kuota dan biaya Google Maps Platform sebelum rilis.

Jangan menaruh API key Google Maps di repositori publik tanpa
pembatasan aplikasi.

## Batas yang jujur

- Kode ini **belum dikompilasi atau diuji di perangkat** pada lingkungan
  pembuatannya karena Flutter SDK dan HP fisik tidak tersedia di sana.
  Uji pertama tetap perlu dilakukan di laptop dan HP-mu.
- Aktivitas berjudul **“Contoh: …”** adalah data contoh agar layar
  tidak kosong. Hapus saja dari Riwayat.
- Sebagian angka langkah/jam aktif harian awal adalah **data contoh
  berlabel**. Nantinya data sepanjang hari direncanakan tersinkron
  dari Redmi Watch 3 lewat Mi Fitness / Health Connect.
- Unduhan **Peta Offline masih simulasi UI**: progres dan status
  tersimpan berjalan, tetapi tile sungguhan belum diunduh. Tile
  offline harus dirender sendiri dari data OpenStreetMap atau memakai
  penyedia yang mengizinkan offline. Jangan mengunduh tile secara
  massal dari `tile.openstreetmap.org`. Atribusi
  © OpenStreetMap contributors tetap ditampilkan.
- **Cuaca membutuhkan internet.** Perekaman, riwayat, rekor,
  statistik, dan area peta yang sudah tersimpan tetap offline.
- **Live tracking membutuhkan internet dan backend/relay** untuk
  benar-benar mengirim posisi ke keluarga. Paket ini mengimplementasikan
  UI, kode bagikan, status lokal, dan tampilan keluarga, bukan servernya.
- GPS dan BLE membutuhkan HP asli. Agar perekaman tidak dimatikan
  sistem saat layar mati, izinkan lokasi yang diperlukan dan keluarkan
  Kayuh dari penghemat baterai di pengaturan HP.
- Perkiraan kalori, BBM, langkah, dan penurunan berat adalah estimasi.
  Patokan penurunan memakai 1 kg lemak ≈ 7.700 kkal defisit dan bukan
  pengganti nasihat medis.
# kayuah
