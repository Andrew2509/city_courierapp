<div align="center">

# 🚚 City Courier App

**Aplikasi Pengiriman Barang On-Demand Berbasis Flutter dengan Arsitektur Dual-Role (Customer & Courier)**

[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10.4%2B-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-3DDC84?style=for-the-badge&logo=android&logoColor=white)](#instalasi)
[![State](https://img.shields.io/badge/State-Provider-7B1FA2?style=for-the-badge)](#tech-stack)
[![HTTPS Only](https://img.shields.io/badge/API-HTTPS%20Only-16A34A?style=for-the-badge&logo=letsencrypt&logoColor=white)](#keamanan)

<p align="center">
  <a href="#download">Download APK</a> •
  <a href="#fitur-utama">Fitur Utama</a> •
  <a href="#tech-stack">Tech Stack</a> •
  <a href="#struktur-proyek">Struktur Proyek</a> •
  <a href="#instalasi">Instalasi</a> •
  <a href="#build-release">Build Release</a> •
  <a href="#keamanan">Keamanan</a>
</p>

</div>

---

<a id="download"></a>

## 📱 Download Aplikasi

Pindai QR Code di bawah menggunakan kamera smartphone Android Anda atau klik tombol unduh untuk mendapatkan rilis APK terbaru:

<div align="center">

| Scan QR Code untuk Download | Informasi Rilis |
| :---: | :--- |
| <img src="https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=https://github.com/Andrew2509/city_courierapp/releases/latest" alt="QR Code Download City Courier APK" width="180" height="180" /> | **Versi Rilis:** `v1.0.0` (Build 1)<br>**Versi Minimum:** Android 7.0 Nougat (API 24)<br>**Target SDK:** Android 16 (API 36)<br>**Format:** Universal Release APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`)<br><br>[![Download APK](https://img.shields.io/badge/Download_APK-Latest_Release-2EA44F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Andrew2509/city_courierapp/releases/latest) |

</div>

> **Catatan Instalasi:** Karena APK dipasang di luar Google Play Store, Android dapat meminta izin pemasangan dari browser/aplikasi pengunduh (*Izinkan dari sumber ini*). Tetap biarkan **Google Play Protect** aktif dan pastikan file berasal dari tautan rilis resmi di atas.

<details>
<summary><strong>Verifikasi Integritas APK (SHA-256 Checksum — v1.0.0)</strong></summary>

```text
0EA225035BAB66DB3B2A05851C37AD8A9FB13FAF80F70E5C5A23BFBB79F969A7  CityCourier-Android-v1.0.0.apk
```

</details>

---

<a id="fitur-utama"></a>

## ✨ Fitur Utama

City Courier menggabungkan dua peran pengguna dalam satu basis kode (*single codebase*) dengan alur kerja operasional yang terintegrasi secara *real-time*.

### 1. 🛒 Mode Customer (Pelanggan)

| Modul | Deskripsi Fitur |
| :--- | :--- |
| **Autentikasi & Keamanan** | Login/registrasi via **Google Sign-In** (Firebase Auth) dan nomor HP (OTP), kelengkapan profil, serta proteksi biometrik (`local_auth`). |
| **Pemesanan Pengiriman** | Deteksi kapasitas kendaraan otomatis (**Motor** & **Mobil**) berdasarkan berat aktual dan berat volumetrik `(P × L × T) / 6000`. |
| **Pemilihan Lokasi POI-First** | Pencarian alamat interaktif via Nominatim/Photon + pin peta OpenStreetMap + catatan patokan kurir, mendukung pickup instan & terjadwal. |
| **Cek Ongkir** | Estimasi tarif antar-wilayah berdasarkan berat aktual/volumetrik yang terintegrasi langsung dengan layanan wilayah & ongkir backend. |
| **Pembayaran & Dompet** | Pembayaran digital multi-kanal (**QRIS**, **Virtual Account**, e-Wallet **DANA / OVO / GoPay / ShopeePay / LinkAja**, gerai retail, dan **COD**) beserta riwayat transaksi. |
| **Pelacakan Real-Time** | Pemantauan status pesanan langsung, posisi kurir di peta, QR/barcode resi, dan kontak cepat via WhatsApp. |

### 2. 🛵 Mode Courier (Kurir)

| Modul | Deskripsi Fitur |
| :--- | :--- |
| **Pendaftaran & Status** | Pengajuan akun kurir serta *toggle* status aktif (`Online` / `Offline`) untuk menerima order masuk. |
| **Alur Pengiriman (`DriverDeliveryFlowScreen`)** | Tahapan terstruktur: *Menjemput Paket* → *Paket Siap Diantar* → *Paket Diperjalanan* → *Tiba di Lokasi Penerima* hingga konfirmasi serah terima (**Proof of Delivery / POD** berbasis foto). |
| **Navigasi 3D MapLibre (`DriverNavigationScreen`)** | Peta vektor 3D menggunakan **MapLibre** + **OpenFreeMap Liberty** (fallback OpenStreetMap), rute dinamis (OSRM / TomTom Routing via backend proxy) dengan *turn-by-turn banner*, kompas adaptif, mode 2D/3D, panduan suara (**TTS**), perintah suara (**STT**), *traffic overlay*, peringatan kemacetan, dan saran rute alternatif. |
| **Dompet & Pendapatan** | Ringkasan penghasilan, riwayat transaksi, penarikan saldo, serta *deep link* tautan e-Wallet (`citycourier://dana/binding/...` & `citycourier://ovo/binding/...`). |

---

<a id="tech-stack"></a>

## 🛠️ Teknologi & Dependensi

| Kategori | Teknologi / Paket |
| :--- | :--- |
| **Framework & Bahasa** | Flutter (`3.50+`) & Dart (`^3.10.4` / `3.14`) |
| **State Management** | `provider` |
| **Backend API** | REST API Laravel Production (`https://www.neonflux.my.id/api`) |
| **Autentikasi & Keamanan** | `firebase_core`, `firebase_auth`, `google_sign_in`, `flutter_secure_storage`, `local_auth` |
| **Peta & Navigasi** | `maplibre`, `flutter_map`, `latlong2`, `geolocator`, `geocoding`, `flutter_compass` |
| **Kamera & Pemindaian** | `camera`, `image_picker`, `mobile_scanner`, `qr_flutter` |
| **Suara & Utilitas** | `flutter_tts`, `speech_to_text`, `webview_flutter`, `app_links`, `url_launcher`, `font_awesome_flutter` |

---

<a id="struktur-proyek"></a>

## 📁 Struktur Proyek

```text
CityCourier-App/
├── android/               # Konfigurasi native Android (Gradle, Manifest, MainActivity)
├── ios/                   # Konfigurasi native iOS
├── web/                   # Konfigurasi target Web
├── assets/                # Gambar, ikon peta (Kurir/Pickup/Dropoff), logo pembayaran, font
├── docs/                  # Dokumentasi teknis API, arsitektur wallet, & spesifikasi fitur
├── lib/
│   ├── controllers/       # Controller navigasi & kondisi lalu lintas
│   ├── core/              # Tema warna, tipografi, konfigurasi peta, utilitas guard
│   ├── data/              # Model data alamat & sumber data
│   ├── models/            # Model domain pengiriman, rute, kendaraan, drop point, traffic
│   ├── providers/         # Provider pencarian alamat & state peta
│   ├── screens/           # Seluruh tampilan Customer, Courier, Auth, Tracking, & Maps
│   ├── services/          # Layanan API backend, autentikasi, routing, ongkir, & keamanan
│   └── widgets/           # Komponen UI reusable (peta, overlay traffic, pembayaran, dll.)
├── test/                  # Unit test & widget test Flutter
└── pubspec.yaml           # Deklarasi dependensi & aset proyek
```

---

<a id="instalasi"></a>

## 💻 Instalasi & Pengembangan

### Prasyarat Sistem
- **Flutter SDK** `3.10.4` atau lebih baru *(diuji pada Flutter `3.50.1` / Dart `3.14.0`)*
- **Android Studio / Android SDK** (Compile/Target SDK `36`, Min SDK `24` / Android 7.0)
- **JDK 17** untuk build Android Gradle
- Perangkat Android fisik (USB Debugging aktif) atau emulator Android

### Menjalankan Secara Lokal

1. **Clone repository & masuk ke direktori proyek:**
   ```bash
   git clone https://github.com/Andrew2509/city_courierapp.git
   cd city_courierapp
   ```

2. **Install seluruh dependensi:**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi Firebase (untuk Google Sign-In):**
   Pastikan `android/app/google-services.json` sudah memuat fingerprint **SHA-1** & **SHA-256** dari `debug.keystore` lokal Anda pada Firebase Console.

4. **Jalankan aplikasi:**
   ```bash
   flutter devices
   flutter run
   ```

---

<a id="build-release"></a>

## 📦 Build Release Android (APK)

1. **Siapkan Release Keystore** *(simpan di luar repository Git)*:
   ```bash
   keytool -genkeypair -v -keystore path/to/citycourier-release.jks -alias citycourier -keyalg RSA -keysize 2048 -validity 10000 -storetype PKCS12
   ```
   Daftarkan **SHA-1** dan **SHA-256** dari keystore release tersebut pada Firebase Console, lalu perbarui `android/app/google-services.json`.

2. **Buat file `android/key.properties`** *(jangan pernah di-commit ke Git)*:
   ```properties
   storePassword=PASSWORD_KEYSTORE_ANDA
   keyPassword=PASSWORD_KEY_ANDA
   keyAlias=citycourier
   storeFile=C:/path/ke/citycourier-release.jks
   ```

3. **Bangun APK Release Universal:**
   ```bash
   flutter build apk --release
   ```
   Output APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## 🧪 Analisis & Pengujian

```bash
# Analisis statis kode Dart/Flutter
flutter analyze

# Menjalankan seluruh unit & widget tests
flutter test
```

---

<a id="keamanan"></a>

## 🔒 Keamanan & Privasi

- Seluruh komunikasi API produksi menggunakan **HTTPS** (`android:usesCleartextTraffic="false"`).
- `android:allowBackup="false"` diaktifkan pada `AndroidManifest.xml` untuk mencegah ekstraksi data lokal melalui ADB backup.
- Izin lokasi sensitif yang tidak diperlukan (`ACCESS_BACKGROUND_LOCATION`) telah dihapus; navigasi aktif kurir berjalan melalui `FOREGROUND_SERVICE_LOCATION`.
- API key pihak ketiga sensitif (seperti TomTom & gerbang pembayaran) dikelola melalui **backend proxy** dan tidak disimpan di dalam source code Flutter.
- File rahasia (`*.jks`, `*.keystore`, `android/key.properties`) serta artefak distribusi dikecualikan melalui `.gitignore`.
