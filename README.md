# City Courier App (Flutter)

Aplikasi mobile pengiriman barang on-demand **City Courier** berbasis **Flutter** yang mendukung dua peran pengguna dalam satu aplikasi: **Customer (Pelanggan)** dan **Courier (Kurir)**.

---

## Fitur Utama

### 1. Mode Customer (Pelanggan)
- **Autentikasi & Keamanan Akun:** Login/registrasi menggunakan Google Sign-In (Firebase Auth) dan nomor HP (OTP), verifikasi profil, serta proteksi biometrik (`local_auth`).
- **Pemesanan Pengiriman (Pickup & Drop-off):**
  - Deteksi kapasitas kendaraan otomatis (**Motor** & **Mobil**) berdasarkan berat aktual dan berat volumetrik `(P × L × T) / 6000`.
  - Pemilihan titik lokasi interaktif berbasis **POI-First** (pencarian alamat Nominatim/Photon + pin peta OpenStreetMap + catatan patokan kurir).
  - Penjadwalan pickup instan maupun terjadwal.
- **Cek Ongkir:** Estimasi tarif pengiriman antar-wilayah berdasarkan berat aktual/volumetrik terintegrasi dengan layanan wilayah & ongkir backend.
- **Pembayaran & Dompet:** Dukungan pembayaran digital (QRIS, Virtual Account, e-Wallet DANA/OVO/GoPay/ShopeePay/LinkAja, gerai retail, dan COD) serta riwayat transaksi.
- **Pelacakan Real-Time:** Pemantauan status pesanan, peta lokasi kurir, QR/barcode resi, dan kontak langsung via WhatsApp.

### 2. Mode Courier (Kurir)
- **Pendaftaran & Status Kurir:** Pengajuan akun kurir serta toggle status aktif (online/offline) untuk menerima pesanan.
- **Alur Pengiriman Lengkap (`DriverDeliveryFlowScreen`):** Tahapan *Menjemput Paket* → *Paket Siap Diantar* → *Paket Diperjalanan* → *Tiba di Lokasi Penerima* hingga konfirmasi serah terima (**Proof of Delivery / POD** dengan foto).
- **Navigasi 3D MapLibre (`DriverNavigationScreen`):**
  - Peta vektor 3D menggunakan **MapLibre** + **OpenFreeMap Liberty** (dengan fallback OpenStreetMap).
  - Rute jalan dinamis (OSRM / TomTom Routing via backend proxy) dengan *turn-by-turn banner*, kompas adaptif, tampilan 2D/3D, panduan suara (TTS), dan perintah suara (*speech-to-text*).
  - Lapisan kondisi lalu lintas (*traffic overlay*), peringatan kemacetan, serta saran rute alternatif.
- **Dompet & Pendapatan Kurir:** Ringkasan penghasilan, riwayat transaksi, penarikan saldo, dan *deep link* tautan e-Wallet (`citycourier://dana/binding/...` & `citycourier://ovo/binding/...`).

---

## Teknologi & Dependensi Utama

| Kategori | Teknologi / Paket |
| :--- | :--- |
| **Framework** | Flutter (`3.50+`) & Dart (`^3.10.4` / `3.14`) |
| **State Management** | `provider` |
| **Backend API** | REST API Laravel Production (`https://www.neonflux.my.id/api`) |
| **Autentikasi** | `firebase_core`, `firebase_auth`, `google_sign_in`, `flutter_secure_storage`, `local_auth` |
| **Peta & Navigasi** | `maplibre`, `flutter_map`, `latlong2`, `geolocator`, `geocoding`, `flutter_compass` |
| **Kamera & Pemindaian** | `camera`, `image_picker`, `mobile_scanner`, `qr_flutter` |
| **Suara & Utilitas** | `flutter_tts`, `speech_to_text`, `webview_flutter`, `app_links`, `url_launcher`, `font_awesome_flutter` |

---

## Struktur Proyek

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

## Prasyarat

- **Flutter SDK** `3.10.4` atau lebih baru (diuji pada Flutter `3.50.1` / Dart `3.14.0`).
- **Android Studio / Android SDK** (Compile/Target SDK 36, Min SDK 24 / Android 7.0).
- **JDK 17** untuk build Android Gradle.
- Perangkat Android fisik (USB Debugging aktif) atau emulator Android.

---

## Menjalankan Aplikasi (Development)

1. **Clone repository:**
   ```bash
   git clone https://github.com/Andrew2509/city_courierapp.git
   cd city_courierapp
   ```

2. **Install dependensi:**
   ```bash
   flutter pub get
   ```

3. **Konfigurasi Firebase (untuk Google Sign-In di perangkat Anda):**
   - Pastikan `android/app/google-services.json` sudah memuat fingerprint **SHA-1** & **SHA-256** dari `debug.keystore` lokal Anda di Firebase Console.

4. **Jalankan aplikasi:**
   ```bash
   flutter devices
   flutter run
   ```

---

## Build Release Android (APK)

1. **Siapkan Release Keystore (simpan di luar repository Git):**
   ```bash
   keytool -genkeypair -v -keystore path/to/citycourier-release.jks -alias citycourier -keyalg RSA -keysize 2048 -validity 10000 -storetype PKCS12
   ```
   Daftarkan **SHA-1** dan **SHA-256** dari keystore release tersebut pada Firebase Console lalu perbarui `android/app/google-services.json`.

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

## Analisis & Pengujian

```bash
# Analisis statis kode Dart/Flutter
flutter analyze

# Menjalankan unit & widget tests
flutter test
```

---

## Keamanan & Privasi

- Seluruh komunikasi API produksi menggunakan **HTTPS** (`android:usesCleartextTraffic="false"`).
- `android:allowBackup="false"` diaktifkan pada `AndroidManifest.xml`.
- API key pihak ketiga sensitif (seperti TomTom & gerbang pembayaran) dikelola melalui proxy backend dan tidak disimpan di dalam source code Flutter.
- File rahasia (`*.jks`, `*.keystore`, `android/key.properties`) serta artefak distribusi dikecualikan melalui `.gitignore`.
