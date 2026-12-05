<div align="center">

<br />

<img src="assets/images/Logo_City_Courier.png" alt="City Courier Logo" width="210" />

# City Courier

**Aplikasi pengiriman barang on-demand berbasis Flutter dengan arsitektur dual-role untuk Customer dan Courier.**

<br />

[![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-0095FC?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10.4%2B-111827?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-API%2024%2B-111827?style=for-the-badge&logo=android&logoColor=3DDC84)](#download)
[![iOS](https://img.shields.io/badge/iOS-Supported-111827?style=for-the-badge&logo=apple&logoColor=white)](#instalasi)
[![Web](https://img.shields.io/badge/Web-Supported-111827?style=for-the-badge&logo=googlechrome&logoColor=white)](#instalasi)
[![API Status](https://img.shields.io/badge/API-HTTPS%20Only-FF5A00?style=for-the-badge&logo=letsencrypt&logoColor=white)](#keamanan)

<br />

<p align="center">
  <a href="#preview">Preview</a> &nbsp;·&nbsp;
  <a href="#download">Download APK</a> &nbsp;·&nbsp;
  <a href="#fitur-utama">Fitur Utama</a> &nbsp;·&nbsp;
  <a href="#teknologi">Teknologi</a> &nbsp;·&nbsp;
  <a href="#struktur-proyek">Arsitektur</a> &nbsp;·&nbsp;
  <a href="#instalasi">Instalasi</a> &nbsp;·&nbsp;
  <a href="#build-release">Build Release</a> &nbsp;·&nbsp;
  <a href="#testing">Testing</a> &nbsp;·&nbsp;
  <a href="#keamanan">Keamanan</a>
</p>

</div>

---

<a id="preview"></a>

## Preview Aplikasi

> [!NOTE]
> Aset tangkapan layar (*screenshot*) antarmuka belum tersimpan di repository. Ganti placeholder di bawah dengan tangkapan layar asli di folder `docs/screenshots/` saat tersedia.

### Customer Interface

| Beranda & Layanan | Pemesanan & Pilih Lokasi | Pembayaran & Cek Ongkir |
| :---: | :---: | :---: |
| `Placeholder: Beranda Customer`<br><sub>`docs/screenshots/customer-home.png`</sub> | `Placeholder: Pickup / Drop-off & Pin POI`<br><sub>`docs/screenshots/customer-location-picker.png`</sub> | `Placeholder: Cek Ongkir & Pembayaran`<br><sub>`docs/screenshots/customer-checkout.png`</sub> |

### Courier Interface

| Dashboard & Status Kurir | Alur Pengiriman (`DriverDeliveryFlowScreen`) | Dompet & Pendapatan |
| :---: | :---: | :---: |
| `Placeholder: Dashboard Online/Offline`<br><sub>`docs/screenshots/courier-home.png`</sub> | `Placeholder: Pickup hingga POD`<br><sub>`docs/screenshots/courier-delivery-flow.png`</sub> | `Placeholder: Saldo & Penarikan`<br><sub>`docs/screenshots/courier-wallet.png`</sub> |

### Navigation & Tracking

| Navigasi 3D MapLibre | Overlay Kondisi Lalu Lintas | Pelacakan Real-Time Customer |
| :---: | :---: | :---: |
| `Placeholder: DriverNavigationScreen 3D`<br><sub>`docs/screenshots/nav-maplibre-3d.png`</sub> | `Placeholder: Traffic & Rute Alternatif`<br><sub>`docs/screenshots/nav-traffic-overlay.png`</sub> | `Placeholder: Live Tracking & Resi QR`<br><sub>`docs/screenshots/customer-tracking.png`</sub> |

<br />

<a id="download"></a>

## Download Aplikasi

Rilis APK Android (`v1.0.0`) dapat diunduh langsung dengan memindai QR Code distribusi (Google Drive) menggunakan kamera Android atau melalui halaman **GitHub Releases**:

<div align="center">

| Scan QR Code | Detail Rilis Android |
| :---: | :--- |
| <img src="docs/assets/citycourier-download-qr.png" alt="QR Code Download APK City Courier" width="180" height="180" /> | **Release Terbaru:** `v1.0.0` (`CityCourier-Android-v1.0.0.apk`)<br>**Ukuran APK:** `137,52 MB` (`144.200.342 bytes`)<br>**Minimum Android:** Android 7.0 Nougat (`API 24`)<br>**Target SDK:** Android 16 (`API 36`)<br>**Format:** Universal Release APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`)<br>**SHA-256:** `56B1E6BC27D3FB0CA9438A848D45A8EEC45FE1AF91141C64EC1343A365379B0C`<br><br>[![Download APK](https://img.shields.io/badge/Download_APK-GitHub_Releases-FF5A00?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Andrew2509/city_courierapp/releases/latest) |

</div>

**Petunjuk Instalasi Singkat:**

1. Pindai QR Code di atas (tautan unduhan Google Drive) atau buka halaman [GitHub Releases terbaru](https://github.com/Andrew2509/city_courierapp/releases/latest), lalu unduh file `CityCourier-Android-v1.0.0.apk`.
2. Buka file APK dari notifikasi unduhan atau folder **Download** pada perangkat Android.
3. Jika Android meminta izin pemasangan dari browser/aplikasi pengunduh, aktifkan **Izinkan dari sumber ini** (*Allow from this source*).
4. Ketuk **Instal**, lalu buka aplikasi **City Courier** dan berikan izin lokasi serta kamera saat diminta.

> [!NOTE]
> Android menampilkan pemberitahuan standar untuk pemasangan APK di luar Google Play Store. Tetap biarkan **Google Play Protect** aktif dan hanya pasang APK dari tautan rilis resmi repository ini.

<br />

<a id="fitur-utama"></a>

## Fitur Utama

City Courier beroperasi dalam satu basis kode (*single codebase*) yang melayani alur pengiriman ujung-ke-ujung antara **Customer** dan **Courier**.

### Customer

- **Autentikasi & Keamanan Akun** — Login dan registrasi via **Google Sign-In** (Firebase Auth) maupun nomor HP (OTP), verifikasi profil, dan proteksi biometrik (`local_auth`).
- **Pemesanan Pickup & Drop-off** — Deteksi kapasitas kendaraan otomatis (**Motor** dan **Mobil**) berdasarkan berat aktual dan berat volumetrik `(P × L × T) / 6000`, mendukung jadwal instan maupun terjadwal.
- **Pemilihan Lokasi POI-First** — Pencarian alamat berbasis Nominatim dan Photon, pin peta interaktif OpenStreetMap, serta catatan patokan untuk kurir.
- **Cek Ongkir** — Estimasi tarif pengiriman antar-wilayah berdasarkan berat aktual/volumetrik yang terhubung langsung ke layanan wilayah dan ongkir backend.
- **Pembayaran & Dompet** — Mendukung **QRIS**, **Virtual Account**, e-Wallet (**DANA**, **OVO**, **GoPay**, **ShopeePay**, **LinkAja**), gerai retail, **COD**, serta riwayat transaksi.
- **Pelacakan Real-Time** — Pantauan status pengiriman langsung, posisi kurir di peta, pemindaian QR/barcode resi, dan tombol kontak cepat via WhatsApp.

### Courier

- **Pendaftaran & Status Aktif** — Alur pengajuan akun kurir dan *toggle* status `Online` / `Offline` untuk menerima pesanan masuk.
- **Alur Pengiriman (`DriverDeliveryFlowScreen`)** — Tahapan terstruktur mulai dari *Menjemput Paket* → *Paket Siap Diantar* → *Paket Diperjalanan* → *Tiba di Lokasi Penerima* hingga konfirmasi serah terima berbasis foto (**Proof of Delivery / POD**).
- **Navigasi 3D MapLibre (`DriverNavigationScreen`)** — Peta vektor 3D (**MapLibre** + **OpenFreeMap Liberty** dengan fallback OpenStreetMap), rute jalan dinamis (OSRM / TomTom Routing via backend proxy), *turn-by-turn banner*, kompas adaptif, mode 2D/3D, panduan suara (**TTS**), perintah suara (**STT**), *traffic overlay*, peringatan kemacetan, dan saran rute alternatif.
- **Dompet & Pendapatan** — Ringkasan penghasilan, riwayat transaksi, penarikan saldo, serta *deep link* penautan e-Wallet (`citycourier://dana/binding/...` dan `citycourier://ovo/binding/...`).

<br />

<a id="teknologi"></a>

## Teknologi dan Dependensi

| Kategori | Teknologi / Paket |
| :--- | :--- |
| **Framework & Programming Language** | Flutter `3.50+` · Dart `^3.10.4` (`3.14`) |
| **State Management** | `provider` |
| **Backend & API** | REST API Laravel Production (`https://www.neonflux.my.id/api`) · `http` |
| **Authentication & Security** | `firebase_core` · `firebase_auth` · `google_sign_in` · `flutter_secure_storage` · `local_auth` |
| **Maps & Navigation** | `maplibre` · `flutter_map` · `latlong2` · `geolocator` · `geocoding` · `flutter_compass` |
| **Camera & Scanner** | `camera` · `image_picker` · `mobile_scanner` · `qr_flutter` |
| **Voice & Utilities** | `flutter_tts` · `speech_to_text` · `webview_flutter` · `app_links` · `url_launcher` · `font_awesome_flutter` |

<br />

<a id="struktur-proyek"></a>

## Arsitektur dan Struktur Proyek

```text
CityCourier-App/
├── android/               # Konfigurasi native Android (Gradle, Manifest, MainActivity)
├── ios/                   # Konfigurasi native iOS
├── web/                   # Konfigurasi target Web
├── assets/                # Logo, ikon peta (Kurir/Pickup/Dropoff), ikon pembayaran, font
├── docs/                  # Dokumentasi teknis API, arsitektur wallet, & spesifikasi fitur
├── lib/
│   ├── controllers/       # Controller navigasi 3D dan lapisan kondisi lalu lintas
│   ├── core/              # Konfigurasi tema, warna, tipografi, peta, dan auth guard
│   ├── data/              # Model data alamat dan sumber data lokal
│   ├── models/            # Model domain pengiriman, rute, kendaraan, drop point, traffic
│   ├── providers/         # State provider pencarian alamat dan peta
│   ├── screens/           # Layar UI Customer, Courier, Auth, Tracking, dan Maps
│   ├── services/          # Integrasi backend API, autentikasi, routing, ongkir, & keamanan
│   └── widgets/           # Komponen UI reusable (overlay peta, navigasi, pembayaran)
├── test/                  # Unit test dan widget test Flutter
└── pubspec.yaml           # Deklarasi dependensi, versi, dan konfigurasi aset
```

**Ringkasan Direktori Utama:**

- `lib/screens/` & `lib/widgets/` memisahkan halaman fitur (Customer, Courier, Maps, Auth) dari komponen antarmuka yang dipakai ulang.
- `lib/controllers/` & `lib/providers/` mengelola *state* reaktif untuk navigasi kurir, kondisi lalu lintas, dan pencarian alamat.
- `lib/services/` menangani seluruh komunikasi HTTP ke backend produksi, autentikasi Firebase, penyimpanan token terenkripsi, dan layanan pemetaan.
- `android/` menyimpan konfigurasi Gradle, signing release, `AndroidManifest.xml`, serta integrasi `google-services.json`.
- `test/` berisi rangkaian pengujian otomatis untuk keamanan akun, navigasi, alur pengiriman, pembayaran, dan layanan wilayah.

<br />

<a id="instalasi"></a>

## Instalasi dan Pengembangan

### 1. System Requirements

- **Flutter SDK** `3.10.4` atau lebih baru *(teruji pada Flutter `3.50.1` / Dart `3.14.0`)*
- **Android Studio / Android SDK** — Compile & Target SDK `36`, Minimum SDK `24` (Android 7.0)
- **JDK 17** untuk kompilasi Android Gradle
- Perangkat Android fisik (USB Debugging aktif) atau Android Emulator

### 2. Clone Repository

```bash
git clone https://github.com/Andrew2509/city_courierapp.git
cd city_courierapp
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Firebase Configuration

Pastikan file `android/app/google-services.json` sudah memuat fingerprint **SHA-1** dan **SHA-256** dari `debug.keystore` lokal Anda yang didaftarkan pada Firebase Console agar fitur **Google Sign-In** berjalan normal.

### 5. Run Application

```bash
flutter devices
flutter run
```

<br />

<a id="build-release"></a>

## Build Release APK

1. **Generate release keystore** *(simpan di luar direktori repository Git)*:

   ```bash
   keytool -genkeypair -v -keystore path/to/citycourier-release.jks -alias citycourier -keyalg RSA -keysize 2048 -validity 10000 -storetype PKCS12
   ```

2. **Konfigurasi `android/key.properties`**:

   ```properties
   storePassword=PASSWORD_KEYSTORE_ANDA
   keyPassword=PASSWORD_KEY_ANDA
   keyAlias=citycourier
   storeFile=C:/path/ke/citycourier-release.jks
   ```

3. **Registrasi fingerprint Firebase**:
   Ekstrak **SHA-1** dan **SHA-256** dari keystore release (`keytool -list -v`), daftarkan pada Firebase Console, lalu perbarui `android/app/google-services.json`.

4. **Build APK Release Universal**:

   ```bash
   flutter build apk --release
   ```

5. **Lokasi output APK**:

   ```text
   build/app/outputs/flutter-apk/app-release.apk
   ```

> [!CAUTION]
> Jangan pernah mengunggah file keystore (`*.jks`, `*.keystore`), file `android/key.properties`, atau password signing ke repository publik maupun Google Drive publik.

<br />

<a id="testing"></a>

## Testing

```bash
# Analisis statis kode Dart/Flutter untuk mendeteksi error tipe, lint, dan potensi bug
flutter analyze

# Menjalankan seluruh rangkaian unit test dan widget test di direktori test/
flutter test
```

- `flutter analyze` memverifikasi kualitas kode secara statis terhadap aturan `analysis_options.yaml` sebelum proses kompilasi.
- `flutter test` memvalidasi logika bisnis, alur UI, keamanan transaksi, navigasi, dan integrasi komponen secara otomatis.

<br />

<a id="keamanan"></a>

## Security & Privacy

- **Komunikasi HTTPS Wajib** — Seluruh koneksi API produksi (`https://www.neonflux.my.id/api`) menggunakan HTTPS dengan `android:usesCleartextTraffic="false"` pada `AndroidManifest.xml`.
- **Proteksi Backup Lokal** — `android:allowBackup="false"` diaktifkan untuk mencegah ekstraksi data lokal aplikasi melalui ADB backup, sementara token sesi disimpan menggunakan `flutter_secure_storage`.
- **Pengelolaan API Key di Backend** — Kunci API sensitif pihak ketiga (seperti TomTom Traffic/Routing dan gerbang pembayaran) dikelola melalui proxy backend Laravel, bukan ditanam pada kode klien Flutter.
- **Perlindungan File Rahasia** — Keystore (`*.jks`, `*.keystore`), `android/key.properties`, `android/local.properties`, dan folder artefak distribusi dikecualikan melalui `.gitignore`.
- **Praktik Keamanan Distribusi APK** — Build distribusi menggunakan mode release yang ditandatangani dengan release keystore khusus (APK Signature Scheme v2) dan hanya meminta izin Android yang benar-benar diperlukan (tanpa `ACCESS_BACKGROUND_LOCATION`).
