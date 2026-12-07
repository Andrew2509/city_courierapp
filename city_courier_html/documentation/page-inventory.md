# Inventaris Lengkap Halaman, Widget, State & Aset — City Courier Flutter → HTML

> **Sumber Audit**: Seluruh 250 file Dart pada `lib/` di `c:\Sidang Akhir Andrew\CityCourier-App\`.  
> **Total Layar (Screens)**: **115** halaman (71 Customer / Auth / Shared / Registrasi Kurir + 44 Courier).  
> **Viewport Target**: `390 px` (mobile-first, 1:1 dengan desain Flutter asli).

---

## 1. Ringkasan Statistik Audit

| Kategori | Jumlah | Keterangan |
|---|---|---|
| Total File Dart di `lib/` | 250 | 1 `main.dart`, 2 controllers, 6 core, 2 data models, 13 models, 2 providers, 115 screen files, 53 screen/shared widget & helper files, 47 service files, 9 root/map/payment/timeline/icon widgets |
| Total Halaman Customer, Auth, Registrasi & Shared | 71 | 8 Entry/Auth/Maps/Shared, 6 Cek Ongkir/Dropoff/Drop Point, 17 Shipping & Checkout Payment, 4 Tracking, 3 History, 7 Profile & Security, 14 Daftar Kurir, 12 Customer Wallet |
| Total Halaman Courier | 44 | 1 Home, 3 Shipment, 14 Delivery & Navigation, 5 Profile, 21 Earnings & Wallet |
| Reusable Widgets & Custom Painters | 53+ | Termasuk 44 ikon vektor `CityCourierCustomIcon`, `BottomNavBar`, `DriverBottomNavigation`, `CityWalletUi`, `ShipmentTimelineWidget`, `MapLibreNavigationView`, `TrafficOverlayWidgets`, dll. |
| Aset Proyek Asli | 58 | 46 gambar (`assets/images/*` + `payment/*`), 4 ikon PNG (`assets/Icon/*`), 4 ilustrasi/GIF (`assets/gift/*`), 4 font TTF (`assets/fonts/*`) |

---

## 2. Inventaris Halaman Customer, Auth, Shared & Registrasi Kurir (71 Halaman)

### 2.1 Entry, Auth, Shared & Maps (8 Halaman)

| # | Class Flutter | File Sumber (`lib/...`) | Target HTML (`customer/pages/...`) | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 1 | `LandingScreen` | `screens/landing_screen.dart` | `landing.html` | Curved Orange Header (`#FA880F`) + Logo + Van Hero | 2 mode (`welcome`, `login` step `phone` & `otp`), Bottom Sheet `'Nomor Belum Terdaftar'`, countdown 30s OTP, shortcut Lacak/Tarif/Bantuan |
| 2 | `CompleteProfileScreen` | `screens/auth/complete_profile_screen.dart` | `complete-profile.html` | `'Lengkapi Data Diri'` + tombol Logout | Dialog konfirmasi Logout, Google card, validasi nama/email/no HP, OTP 6 digit + cooldown, verified banner, tombol `'Pilih dari Peta'` |
| 3 | `HomeScreen` | `screens/home_screen.dart` | `home.html` | Gradient Putih→Oranye (`#EC5B13`), Troli Box, Logo | State Biometric Lock, Guest vs Authenticated (`AuthGuard` dialog), `FloatingActiveOrderWidget` (compact pill & expanded card), `BottomNavBar` (tab 0), banner Daftar Kurir (loading/pending dialog) |
| 4 | `HelpScreen` | `screens/help/help_screen.dart` | `help.html` | `SliverAppBar` (`220px`, `#EC5B13`, `Bantuan.png`) | Input cari bantuan, kartu WhatsApp & Email, 4 `ExpansionTile` FAQ, Light/Dark |
| 5 | `FeatureUnderDevelopmentScreen` | `screens/home/feature_under_development_screen.dart` | `feature-under-development.html` | `'Dalam Pengembangan'` | Radial gradient ambient circles, ilustrasi `dalam_pengembangan.png`, tombol `'Kembali'` |
| 6 | `AddressSearchScreen` | `screens/maps/address_search_screen.dart` | `address-search.html` | `'Cari Alamat'` + tombol Clear | State Idle (`<3` char), Loading, Results, Empty/Network Error (`Coba Lagi`, `Pilih Lokasi pada Peta`, `Isi Alamat Manual`), approximate suggestions |
| 7 | `LocationPickerScreen` | `screens/maps/location_picker_screen.dart` | `location-picker.html` | Floating Pill Search Bar (`48px`) | Peta OSM/Carto Voyager toggle, center pin `#FF5A00`, Search results dropdown, GPS accuracy warning, Dialog GPS/Izin, Bottom Sheet `'Catatan Patokan'` & `'Lengkapi Alamat Manual'`, persistent bottom sheet |
| 8 | `DropPointPickerScreen` | `screens/location/drop_point_picker_screen.dart` | `drop-point-picker.html` | `'Pilih Titik Antar'` + GPS button | Peta interaktif, center pin `#EC5B13`, loading geocoding state, floating confirmation card |

### 2.2 Cek Ongkir, Dropoff & Drop Point (6 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 9 | `CekOngkirScreen` | `screens/home/cek_ongkir/cek_ongkir_screen.dart` | `cek-ongkir.html` | Gradient `#EC5B13` `'Cek Ongkir'` | Input Pengirim/Penerima via peta (`resolving` spinner, matched green border), input Berat & P×L×T, kalkulasi berat volume `(P×L×T)/6000` real-time, validasi |
| 10 | `EstimationResultScreen` | `screens/home/cek_ongkir/estimation_result_screen.dart` | `estimation-result.html` | `#EC5B13` `'Hasil Estimasi'` | Loading, Error (`Coba Lagi`), Empty, list layanan kurir + selected highlight, sticky CTA `'Pesan Sekarang'` (via `AuthGuard`) |
| 11 | `DropoffScreen` | `screens/home/dropoff/dropoff_screen.dart` | `dropoff.html` | Gradient `#EC5B13` `'Dropoff Paket'` + `'Riwayat'` | Kartu Pengirim, Penerima, Drop Point (`Pilih`/`Terpilih`), Info Barang (unsaved/saved), Layanan Pengiriman, Collapsed vs Expanded bottom bar |
| 12 | `DropoffServiceSelectionScreen` | `screens/home/dropoff/dropoff_service_selection_screen.dart` | `dropoff-service-selection.html` | `'Pilih Layanan Pengiriman'` | Filter chip kategori (`Semua`/`Reguler`/`Express`/`Cargo`), Loading/Error, radio kartu kurir, 2 `Switch` Add-ons (Asuransi +Rp2.500, Packing Kayu +Rp50.000), sticky footer |
| 13 | `DropPointScreen` | `screens/home/drop_point/drop_point_screen.dart` | `drop-point.html` | Translucent `'Drop Point'` / `'Pilih Lokasi Drop Point'` | Toggle `'Map View'` vs `'List View'`, Search bar, 4 Filter pills (`Semua`, `24 Jam`, `Terdekat`, `Rating`), carousel horizontal di peta, state Loading/Error/Empty, `selectionMode` |
| 14 | `DropPointDetailScreen` | `screens/home/drop_point/drop_point_detail_screen.dart` | `drop-point-detail.html` | Floating back button di atas peta OSM | Sheet scrollable radius 32, `'Petunjuk Arah'`, jam operasional, rating bintang interaktif (1–5) + form ulasan, sticky CTA `'Kirim Paket dari Sini'` |

### 2.3 Shipping & Checkout Payment (17 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 15 | `PickupScreen` | `screens/home/shipping/pickup_screen.dart` | `pickup.html` | Gradient `#EC5B13` `'Request Pickup'` | Pengirim/Penerima, Jadwal Standar vs Khusus (`Hari Ini`/`Besok` + `PickupTimeBottomSheet` 3 wheel picker), Info Barang, `VehicleSelectionSection` + `CityCourierVehicleBottomSheet` (5 armada), Collapsed/Expanded footer |
| 16 | `SelectSenderScreen` | `screens/home/shipping/select_sender_screen.dart` | `select-sender.html` | `'Pilih Pengirim'` / `'Pilih Penerima'` + `'+'` | Search bar, tab `'Semua'`/`'Favorit'`, toggle favorite hati, highlight `'Alamat Utama'`, Empty & Loading states |
| 17 | `AddSenderScreen` | `screens/home/shipping/add_sender_screen.dart` | `add-sender.html` | `'Tambah Pengirim Baru'` / `'Tambah Penerima Baru'` | Input Nama/HP, `'Pilih dari Peta'`, banner warning wilayah tak cocok, trigger `'Pilih Wilayah Manual'`, kode pos, loading saving |
| 18 | `SelectRegionScreen` | `screens/home/shipping/select_region_screen.dart` | `select-region.html` | `'Pilih Wilayah'` + Stepper 1/4 | GPS Auto-detect card, 6 chip provinsi populer, Search bar, list radio, Loading/Empty/Error |
| 19 | `SelectRegencyScreen` | `screens/home/shipping/select_regency_screen.dart` | `select-regency.html` | `'Pilih Wilayah'` + Stepper 2/4 | Context card Provinsi, Search bar, list radio Kabupaten/Kota, Loading/Empty/Error |
| 20 | `SelectDistrictScreen` | `screens/home/shipping/select_district_screen.dart` | `select-district.html` | `'Pilih Wilayah'` + Stepper 3/4 | Context card Kota/Kab, Search bar, list radio Kecamatan, Loading/Empty/Error |
| 21 | `SelectSubDistrictScreen` | `screens/home/shipping/select_subdistrict_screen.dart` | `select-subdistrict.html` | `'Pilih Wilayah'` + Stepper 4/4 | Context card Kecamatan, Search nama/kode pos, list radio + badge kode pos, CTA `'Simpan & Gunakan Wilayah'` |
| 22 | `ItemInfoScreen` | `screens/home/shipping/item_info_screen.dart` | `item-info.html` | `#FF5A00` `'Informasi Barang'` | Segmented `Dokumen`/`Barang`, dropdown Kategori, Berat (`Kg`/`Gram`) + Qty stepper, P×L×T, `ShippingWeightSection` + Dialog rumus, `VehicleSelectionSection` (auto-detect & Bottom Sheet 5 armada + Over Capacity warning), Foto 0–3 + Bottom Sheet kamera/galeri + Lightbox |
| 23 | `SelectServiceScreen` | `screens/home/shipping/select_service_screen.dart` | `select-service.html` | `#EC5B13` `'Pilih Layanan'` *(Legacy/Unused)* | Kartu pilih kendaraan, 2 Switch (Asuransi & Packing Kayu), info box, bottom total CTA |
| 24 | `SelectCourierScreen` | `screens/home/shipping/select_courier_screen.dart` | `select-courier.html` | `#EC5B13` `'PILIH KENDARAAN'` *(Legacy/Orphaned)* | Checkbox `'Jadwalkan Pickup'` + `PickupTimeBottomSheet`, 5 kartu kendaraan (eligible/ineligible/overCapacity) |
| 25 | `ConfirmationScreen` | `screens/home/shipping/confirmation_screen.dart` | `confirmation.html` | `'Konfirmasi Pesanan'` / `'Ringkasan Dropoff'` | Ringkasan jadwal/Drop Point, rute Pengirim→Penerima, paket & dimensi, rincian biaya, Dialog `'Koneksi Timeout'`, loading `'Memproses Pesanan...'` |
| 26 | `PaymentMethodScreen` | `screens/home/shipping/payment_method_screen.dart` | `payment-method.html` | `'Checkout'` + badge `'10mn'` | Ringkasan ongkir, kartu Tunai/COD/City Wallet (blocked/frozen state), Accordion E-Wallet/VA/QRIS, `TransactionPinPromptSheet`, notice retry, Empty & Loading states |
| 27 | `DirectPaymentConfirmationScreen` | `screens/home/shipping/payment/direct_payment_confirmation_screen.dart` | `payment-direct-confirmation.html` | `'Pesanan Berhasil'` + Help | Kartu tiket digital (Pickup vs Dropoff), QR code (`176px`), copy resi, badge COD/TUNAI, tombol `'Live Tracking'`, `'Bagikan ke WA'`, `'Kembali ke Beranda'` |
| 28 | `VirtualAccountConfirmationScreen` | `screens/home/shipping/payment/virtual_account_confirmation_screen.dart` | `payment-va-confirmation.html` | `'Pembayaran'` | Countdown `HH:MM:SS`, nomor VA 4-digit + `'Salin'`, 2 `ExpansionTile` (Mobile Banking & ATM), Dialog Sukses/Konfirmasi Batal, button `'Cek Status Pembayaran'` |
| 29 | `EWalletConfirmationScreen` | `screens/home/shipping/payment/e_wallet_confirmation_screen.dart` | `payment-ewallet-confirmation.html` | `'Pembayaran'` | Countdown, QRIS `190px` + `'Salin kode QR'` atau tombol `'Buka Aplikasi'`, `ExpansionTile` petunjuk, Dialog Sukses/Expired/Batal |
| 30 | `HostedPaymentScreen` | `screens/home/shipping/payment/hosted_payment_screen.dart` | `payment-hosted.html` | `'Pembayaran'` + PopupMenu + Refresh | Countdown, status pill (`pending`/`paid`/`expired`), Embedded WebView preview (`480px`, error state), Bottom Sheet hasil pembayaran, Dialog Batal |
| 31 | `CreditCardConfirmationScreen` | `screens/home/shipping/payment/credit_card_confirmation_screen.dart` | `payment-credit-card-confirmation.html` | `'Konfirmasi Kartu Kredit'` *(Stub)* | Teks placeholder `'Konfirmasi Pembayaran Kartu Kredit senilai ... (Duitku API Soon)'` |

### 2.4 Tracking (4 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 32 | `TrackingScreen` | `screens/home/tracking/tracking_screen.dart` | `tracking.html` | `#EC5B13` `'Lacak Paket'` + `'Panduan'` | Floating search card, tombol QR & `'Cari'`, list `'Riwayat Pencarian'` (status active/completed) + `'Hapus Semua'` |
| 33 | `TrackingDetailScreen` | `screens/home/tracking/tracking_detail_screen.dart` | `tracking-detail.html` | Logo + `'Live Delivery Tracking'` + `'● Live'` | Peta OSM + rute + overlay bar + zoom `+/-`, `DraggableScrollableSheet`, status pill (`pending`/`assigned`/`delivering`/`delivered`/`cancelled`), kurir + WA, timeline + lightbox foto bukti, QR, `CourierReviewSection` (1–5 bintang), Bottom Sheet & Dialog Pembatalan (`<=2 jam` lock) |
| 34 | `BarcodeScannerScreen` | `screens/home/tracking/barcode_scanner_screen.dart` | `barcode-scanner.html` | Overlay `'Pindai Resi'` + Back + Flash | Viewfinder cutout (`0.75w`) + laser animasi oranye, camera error state, tombol Galeri & Manual |
| 35 | `ScannerGuideScreen` | `screens/home/tracking/scanner_guide_screen.dart` | `scanner-guide.html` | `'Panduan Scan Barcode'` | 3 tips pemindaian + ikon, tombol `'Saya Mengerti'` |

### 2.5 History (3 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 36 | `ShippingHistoryScreen` | `screens/history/shipping_history_screen.dart` | `shipping-history.html` | `'Riwayat Pengiriman'` | Search bar, 6 Filter chips (`Semua`, `Menunggu`, `Diproses`, `Dalam Pengiriman`, `Selesai`, `Dibatalkan`), `ShippingCardWidget` + review badge, `'Muat Lebih Banyak'`, Empty/Error/Loading, `BottomNavBar` (tab 1) |
| 37 | `ShipmentStatusListScreen` | `screens/history/shipment_status_list_screen.dart` | `shipment-status-list.html` | Dinamis (`Dikonfirmasi`, `Diambil`, dll.) | List kartu per status, Loading dialog, Fallback `DraggableScrollableSheet` detail pengiriman, Empty/Error |
| 38 | `UnpaidListScreen` | `screens/history/unpaid_list_screen.dart` | `unpaid-list.html` | `'Belum Bayar'` | Kartu tagihan pending + `PaymentBrandLogo` + VA/QR info, tombol `'Bayar Sekarang'`, Empty/Error/Loading |

### 2.6 Profile & Keamanan Akun (7 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 39 | `ProfileScreen` | `screens/profile/profile_screen.dart` | `profile.html` | Gradient `ProfileHeader` (+ Switch `Akun Personal`/`Akun Kurir`) | `ProfileWalletCard` (eye toggle, 4 aksi), `ProfileStatsGrid` (6 status + badge), `ProfileNavigationGrid` (3×2 + status Daftar Kurir), `ProfileSettingsList` (`ClearCacheDialog`), `ProfileLogoutButton` (Dialog Keluar), `BottomNavBar` (tab 2) |
| 40 | `EditProfileScreen` | `screens/profile/edit_profile_screen.dart` | `edit-profile.html` | `'Profil Saya'` + `'Simpan'` | Avatar squircle + Bottom Sheet Kamera/Galeri, read-only Google email, OTP verifikasi HP, `'Pilih dari Peta'`, notice alamat utama |
| 41 | `FavoriteAddressScreen` | `screens/profile/favorite_address_screen.dart` | `favorite-address.html` | `'Alamat Favorit'` + `'+'` | Filter `'Semua'`/`'Favorit'`, `PopupMenuButton` per baris (Jadikan Utama/Favorit/Hapus), Dialog hapus, Empty/Loading |
| 42 | `AccountSecurityScreen` | `screens/profile/keamanan_akun/account_security_screen.dart` | `account-security.html` | `'Keamanan Akun'` + Bell alert | Kartu skor (`strong`/`medium`/`weak` + modal 4 lapis), Verifikasi Akun, PIN, Switch Biometrik (+ modal uji), Perangkat & Riwayat, Alert keamanan, Dialog Keluar Semua Perangkat, Toast overlay |
| 43 | `SecurityPinScreen` | `screens/profile/keamanan_akun/widgets/security_pin_screen.dart` | `security-pin.html` | `'Buat/Ubah PIN Transaksi'` | 4 langkah state (`verifyCurrent`, `verifyOtp`, `enterNew`, `confirmNew`), 6 dot animasi, keypad 3×4, validasi PIN lemah, inline error |
| 44 | `SecurityPhoneScreen` | `screens/profile/keamanan_akun/widgets/security_phone_screen.dart` | `security-phone.html` | `'Verifikasi Akun'` | Banner Terverifikasi / Perlu Verifikasi, tombol `'Ubah'`/`'Verifikasi'`, Dialog ubah nomor + OTP 6 digit + cooldown |
| 45 | `SecurityDevicesScreen` | `screens/profile/keamanan_akun/widgets/security_devices_screen.dart` | `security-devices.html` | `'Perangkat Tepercaya'` / `'Riwayat Aktivitas'` | Segmented tab (`Perangkat Aktif` vs `Riwayat Keamanan`), badge `'Sesi Ini'`, tombol `'Hapus'` + Dialog konfirmasi, badge severity log |

### 2.7 Pendaftaran Mitra Kurir (`daftar_kurir`, 14 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / Step | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 46 | `InformasiPendaftaranScreen` | `screens/profile/daftar_kurir/views/informasi_pendaftaran_screen.dart` | `daftar-kurir-informasi.html` | `'Pendaftaran Mitra Kurir'` | Hero icon, 3 kartu info (Keuntungan, Persyaratan, Info Penting), banner, CTA `'Mulai Pendaftaran'` |
| 47 | `KriteriaPersyaratanScreen` | `screens/profile/daftar_kurir/views/kriteria_persyaratan_screen.dart` | `daftar-kurir-kriteria.html` | `'Siapkan Dokumen Anda'` | 7 kartu checklist dokumen & syarat, CTA `'Lanjutkan Pendaftaran'` |
| 48 | `NomorHpScreen` | `screens/profile/daftar_kurir/views/nomor_hp_screen.dart` | `daftar-kurir-nomor-hp.html` | `'Nomor HP'` (Step 1/4) | Prefix `+62`, checkbox Syarat & Kebijakan, disabled vs active vs loading CTA |
| 49 | `VerifikasiOtpScreen` | `screens/profile/daftar_kurir/views/verifikasi_otp_screen.dart` | `daftar-kurir-verifikasi-otp.html` | `'Verifikasi'` (Step 1/4) | 6 kotak OTP terpisah (gap tengah), timer 60s `(MM:SS)` kirim ulang, loading/error state |
| 50 | `PilihAreaScreen` | `screens/profile/daftar_kurir/views/pilih_area_screen.dart` | `daftar-kurir-pilih-area.html` | `'Pilih Area Operasional'` (Step 2/4) | Banner deteksi GPS (loading vs terdeteksi), search bar, list radio kota, empty states |
| 51 | `PilihKendaraanScreen` | `screens/profile/daftar_kurir/views/pilih_kendaraan_screen.dart` | `daftar-kurir-pilih-kendaraan.html` | `'Jenis Kendaraan'` (Step 2/4) | 2 kartu radio (`Motor` & `Mobil`), border aktif `#FA880F` 2px |
| 52 | `DataDiriScreen` | `screens/profile/daftar_kurir/views/data_diri_screen.dart` | `daftar-kurir-data-diri.html` | `'Data Diri'` (Step 2/4) | 2 kartu form (Nama, NIK 16 digit, Tempat/Tanggal lahir date picker, Dropdown Jenis Kelamin, Email, Alamat, Kota), ikon valid hijau / error merah |
| 53 | `DataKendaraanScreen` | `screens/profile/daftar_kurir/views/data_kendaraan_screen.dart` | `daftar-kurir-data-kendaraan.html` | `'Data Kendaraan'` (Step 2/5) | 3 field (Merek, Tahun, Nomor Polisi) |
| 54 | `UploadDokumenScreen` | `screens/profile/daftar_kurir/views/upload_dokumen_screen.dart` | `daftar-kurir-upload-dokumen.html` | `'Upload Dokumen'` (Step 3/4) | 4 kartu (`KTP`, `SIM`, `STNK`, `SKCK`): dashed border oranye `'Belum diunggah'` vs solid `'Berhasil diunggah'` + hapus |
| 55 | `VerifikasiKtpScreen` | `screens/profile/daftar_kurir/views/verifikasi_ktp_screen.dart` | `daftar-kurir-verifikasi-ktp.html` | `'Verifikasi KTP'` (Step 4/4) | Viewfinder `16:10` dengan 4 bracket sudut + ikon KTP, mode capture vs preview (`Simpan` & `Foto Ulang`), kartu tips |
| 56 | `FotoWajahScreen` | `screens/profile/daftar_kurir/views/foto_wajah_screen.dart` | `daftar-kurir-foto-wajah.html` | `'Verifikasi Wajah'` (Step 4/4) | Viewfinder lingkaran `256x256` dengan dashed border & bracket, kartu Tips Foto Wajah, shutter lingkaran |
| 57 | `ReviewPendaftaranScreen` | `screens/profile/daftar_kurir/views/review_pendaftaran_screen.dart` | `daftar-kurir-review.html` | `'Review Pendaftaran'` | 4 kartu ringkasan (Data Diri, Area & Kendaraan, Detail Kendaraan, Status Dokumen Terlampir/Belum) |
| 58 | `PersetujuanScreen` | `screens/profile/daftar_kurir/views/persetujuan_screen.dart` | `daftar-kurir-persetujuan.html` | `'Persetujuan'` | 5 poin S&K mitra kurir, checkbox persetujuan, state submitting `'Mengirim...'` |
| 59 | `StatusPendaftaranScreen` | `screens/profile/daftar_kurir/views/status_pendaftaran_screen.dart` | `daftar-kurir-status.html` | `'Status Pendaftaran'` | Hero badge Terkirim/Diverifikasi, timeline 4 tahap (`done`/`active`/`pending`), CTA `'Kembali ke Beranda'` |

### 2.8 Customer Wallet (12 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 60 | `CustomerWalletDashboardScreen` | `screens/wallet/customer_wallet_dashboard_screen.dart` | `wallet-dashboard.html` | Orange Hero `'City Wallet Saya'` + Refresh | Biometric Lock state, Frozen Wallet banner, Top-Up disabled admin state, `WalletFloatingBalanceCard` (mask toggle), `WalletDashboardHistoryCard` (empty/error/6 item) |
| 61 | `TopupAmountScreen` | `screens/wallet/topup_amount_screen.dart` | `wallet-topup-amount.html` | `'Top-Up City Wallet'` | Hero balance card, input nominal + 6 preset chips, Bottom Sheet `'Pilih Metode Pembayaran'`, ringkasan, `TransactionPinPromptSheet` |
| 62 | `TopupMethodScreen` | `screens/wallet/topup_method_screen.dart` | `wallet-topup-method.html` | `'Pilih Metode Top-Up'` | Hero nominal card, radio list metode + `PaymentBrandLogo`, unavailable amber banner, auth PIN/biometrik |
| 63 | `TopupInstructionScreen` | `screens/wallet/topup_instruction_screen.dart` | `wallet-topup-instruction.html` | `'Instruksi Top-Up'` | Mode QRIS (`185px` QR) vs VA (`Salin`), Cara Pembayaran bernomor, `'Periksa Status Pembayaran'`, tombol simulasi (non-prod) |
| 64 | `TopupStatusScreen` | `screens/wallet/topup_status_screen.dart` | `wallet-topup-status.html` | `'Status Top-Up'` | State `paid/settled` (hijau) vs `pending` (amber), detail referensi & kanal |
| 65 | `WalletPaymentConfirmationScreen` | `screens/wallet/wallet_payment_confirmation_screen.dart` | `wallet-payment-confirmation.html` | `'Pembayaran City Wallet'` | Struk pembayaran lunas (Pickup vs Dropoff), copy Resi/Referensi, tombol `'Lacak Pesanan'` & `'Kembali ke Beranda'` |
| 66 | `WalletTransactionsScreen` | `screens/wallet/wallet_transactions_screen.dart` | `wallet-transactions.html` | `'Riwayat Transaksi'` + Refresh | 5 Filter `ChoiceChip` (`Semua`, `Top-Up`, `Pembayaran`, `Refund`, `Withdrawal`), list `WalletTxTile`, pagination, Empty/Error |
| 67 | `WalletTransactionDetailScreen` | `screens/wallet/wallet_transaction_detail_screen.dart` | `wallet-transaction-detail.html` | `'Detail Transaksi'` | `WalletReceiptPaper` (header oranye + kertas struk bergerigi bawah + dashed divider), tombol `'Bagikan'` & `'Selesai'` |
| 68 | `CustomerWithdrawalScreen` | `screens/wallet/customer_withdrawal_screen.dart` | `wallet-withdrawal.html` | `'Tarik Dana'` | 4 langkah (Bank/E-Wallet toggle, chips tujuan tersimpan + Dropdown + Name Inquiry banner, nominal + chips, rincian), Locked state, `TransactionPinPromptSheet`, list riwayat penarikan |
| 69 | `CustomerWithdrawalStatusScreen` | `screens/wallet/customer_withdrawal_status_screen.dart` | `wallet-withdrawal-status.html` | `'Status & Detail Penarikan'` | State `completed`/`failed`/`pending-processing`, auto-sync indicator, detail & timestamps |
| 70 | `PayoutDestinationsScreen` | `screens/wallet/payout_destinations_screen.dart` | `wallet-payout-destinations.html` | `'Rekening & E-Wallet'` | List rekening default/verified + `'Jadikan Default'`, Empty/Error, Modal Bottom Sheet `'Tambah Rekening / E-Wallet'` + Name Inquiry |
| 71 | `CustomerRefundScreen` | `screens/wallet/customer_refund_screen.dart` | `wallet-refund.html` | `'Pengajuan Refund'` | Notice admin review, Dropdown pesanan lunas + input alasan (jika empty tampil empty card), riwayat refund + status chips |

---

## 3. Inventaris Halaman Courier (44 Halaman)

### 3.1 Courier Home (1 Halaman)

| # | Class Flutter | File Sumber (`lib/...`) | Target HTML (`courier/pages/...`) | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 72 | `DriverHomeScreen` | `screens/courier/ci_word/home/driver_home_screen.dart` | `driver-home.html` | Greeting `'Halo, <Nama> 👋'` + subtitle | 3 state ketersediaan (`Online`, `Offline`, `Sedang Mengantar`/Busy) dengan toggle switch, kartu `'Ringkasan Hari Ini'` (3 metrik), kartu pesanan aktif (`assigned` terjadwal vs aktif), kartu order baru (`Terima` / `Lihat Detail`), `DriverBottomNavigation` (tab 0) |

### 3.2 Courier Shipment (3 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 73 | `DriverShipmentScreen` | `screens/courier/ci_word/shipment/driver_shipment_screen.dart` | `driver-shipment.html` | `'Manajemen Shipment'` + Refresh | 6 Tab horizontal (`Semua`, `Pesanan Baru`, `Ditugaskan`, `Dalam Proses`, `Selesai`, `Dibatalkan`), kartu order kontekstual (Accept/Reject/WA/Maps/Pickup/Deliver), Bottom Sheet `'Tolak Pesanan?'` (6 radio + alasan), `DriverBottomNavigation` (tab 1) |
| 74 | `DriverDetailShipmentScreen` | `screens/courier/ci_word/shipment/driver_detail_shipment_screen.dart` | `driver-detail-shipment.html` | Floating top bar (`Pesanan Diterima`/`Detail Pesanan`) | Peta OSM 48% + `TrafficMapFloatingControls` + Draggable sheet 58%, badge pendapatan kurir, jadwal pickup, 3 WA buttons, `ShipmentTimelineWidget` + lightbox foto bukti, Bottom Sheet Batal/Tolak/Lapor Kendala, Dialog Hasil & Pending Admin Approval |
| 75 | `DriverDetailShipmentScreen` (Order Detail) | `screens/courier/ci_word/shipment/driver_order_detail_screen.dart` | `driver-order-detail.html` | `'Detail Pengiriman'` *(Legacy)* | Banner status, peta `240px` atau foto bukti, rute dengan WA button, detail paket, sticky bottom CTA |

### 3.3 Courier Delivery & Navigation (14 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 76 | `DriverStartPickupScreen` | `screens/courier/ci_word/delivery/driver_start_pickup_screen.dart` | `driver-start-pickup.html` | Floating pill `'Menuju Titik Penjemputan'` | Peta OSM + marker kurir & pickup, bottom sheet kontak WA, `'Navigasi Sekarang'`, `'Saya Sudah Tiba di Lokasi'` |
| 77 | `DriverDeliveryFlowScreen` | `screens/courier/ci_word/delivery/driver_delivery_flow_screen.dart` | `driver-delivery-flow.html` | Dinamis 4 fase (`Menjemput Paket`..`Tiba di Lokasi Penerima`) | 4 fase (`pickingUp`, `pickedUp`, `delivering`, `arrived`), peta + `TrafficMapFloatingControls` + Nav FAB, 3-step stepper, order card + WA, Bottom Sheet `'Laporkan Kendala Pickup'`, Dialog konfirmasi kembali, `DriverBottomNavigation` (tab 1) |
| 78 | `DriverNavigationScreen` | `screens/courier/ci_word/delivery/driver_navigation_screen.dart` | `driver-navigation.html` | `NavigationTurnBanner` (`#0A6051` + `'Kemudian'`) | MapLibre 3D/2D + bangunan 3D + rute + overlay traffic, banner Off-route/Accuracy, Speedometer + `'Tengahkan'`, Kompas, `3D/2D`, Sound, Zoom `+/-`, Insiden FAB, Bottom Sheet expandable + WA + Rute Alternatif Sheet + Lapor Insiden Sheet + Arrived Card + Dialog `'Akhiri navigasi?'` |
| 79 | `DriverNavigationPickupScreen` | `screens/courier/ci_word/delivery/driver_navigation_pickup_screen.dart` | `driver-navigation-pickup.html` | Wrapper `DriverNavigationScreen(pickup)` | Mode navigasi fase `pickup` (`Menuju Pengirim`) |
| 80 | `DriverNavigationDeliveryScreen` | `screens/courier/ci_word/delivery/driver_navigation_delivery_screen.dart` | `driver-navigation-delivery.html` | Wrapper `DriverNavigationScreen(delivery)` | Mode navigasi fase `delivery` (`Menuju Penerima`) |
| 81 | `CourierNavigationScreen` | `screens/maps/courier_navigation_screen.dart` | `courier-navigation.html` | `NavigationTurnBanner` (`FlutterMap` variant) | Peta OSM + traffic overlay + `RouteCongestionAlertCard` + `showRouteAlternativesSheet`, state Loading/PermissionDenied/LocationDisabled/Error/Arrived, tombol Recenter/Cancel, Dialog `'Akhiri navigasi?'` |
| 82 | `DriverAtDeliveryScreen` | `screens/courier/ci_word/delivery/driver_at_delivery_screen.dart` | `driver-at-delivery.html` | Floating green pill `'Tiba di Lokasi Pengantaran'` + `'Navigasi'` | Peta OSM + traffic overlay + GPS/Zoom, kartu tujuan + WA, CTA `'Konfirmasi Pesanan Diterima'` |
| 83 | `DriverPhotoCaptureScreen` | `screens/courier/ci_word/delivery/driver_photo_capture_screen.dart` | `driver-photo-capture.html` | `'Foto Bukti Pengiriman'` | Viewfinder kamera `480px` + banner panduan, bar kontrol (`Batal`, Shutter, `Lampu`), kartu Tips Foto |
| 84 | `DriverConfirmScreen` | `screens/courier/ci_word/delivery/driver_confirm_screen.dart` | `driver-confirm.html` | `'Konfirmasi Penerima'` | Ringkasan order & alamat, grid upload foto POD (`Kamera` / `Galeri` dengan dashed border & preview hapus), tombol `'Konfirmasi Penerimaan'`, Dialog konfirmasi kembali, `DriverBottomNavigation` |
| 85 | `DriverDeliveryConfirmationScreen` | `screens/courier/ci_word/delivery/driver_delivery_confirmation_screen.dart` | `driver-delivery-confirmation.html` | `'Delivery Confirmation'` | Banner status oranye, kartu penerima + WA, 2 Switch verifikasi, area foto bukti, ringkasan paket, bottom sheet WA/Lapor Masalah/Selesaikan |
| 86 | `DriverDeliveryInProgressScreen` | `screens/courier/ci_word/delivery/driver_delivery_in_progress_screen.dart` | `driver-delivery-in-progress.html` | `'Pengiriman Dalam Proses'` *(Legacy)* | Status transit, kontak Pengirim & Penerima + WA, detail alamat & paket, CTA `'Tiba di Lokasi Pengantaran'` |
| 87 | `DriverCompleteScreen` | `screens/courier/ci_word/delivery/driver_complete_screen.dart` | `driver-complete.html` | `'Pengiriman Selesai'` + check hijau | Peta OSM `170px`, stepper 3 langkah selesai, kartu ringkasan COD/Lunas, dual CTA (`Lihat Riwayat` / `Ke Beranda`), `DriverBottomNavigation` |
| 88 | `DriverDeliveryCompleteScreen` | `screens/courier/ci_word/delivery/driver_delivery_complete_screen.dart` | `driver-delivery-complete.html` | `'Pengiriman Selesai'` *(Legacy Teal)* | Banner ilustrasi `#1A9E8C`/`#FA880F`, kartu detail + pendapatan, CTA `'Kembali ke Dasbor'` & `'Lihat Riwayat Pesanan'` |
| 89 | `DriverDeliverySummaryScreen` | `screens/courier/ci_word/delivery/driver_delivery_summary_screen.dart` | `driver-delivery-summary.html` | `'Ringkasan Pengiriman Selesai'` *(Legacy Teal)* | Hero `'Pesanan Berhasil Diantar!'`, kartu summary, dual CTA |

### 3.4 Courier Profile (5 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 90 | `DriverProfileScreen` | `screens/courier/ci_word/profile/driver_profile_screen.dart` | `driver-profile.html` | Gradient Header + Switch `Akun Kurir`/`Akun Personal` | Banner lengkapi profil, Kartu City Wallet Kurir (eye toggle + Dompet/Tarik Dana/Pendapatan), Grid 4 Statistik, Menu Akun (`Edit Profil`, `Keamanan Akun`, `Rating & Ulasan`, `Pengaturan`, `Pusat Bantuan`), Menu Pengaturan (`ClearCacheDialog`), `ProfileLogoutButton`, `DriverBottomNavigation` (tab 3) |
| 91 | `DriverAccountInfoScreen` | `screens/courier/ci_word/profile/driver_account_info_screen.dart` | `driver-account-info.html` | `'Informasi Akun'` + Edit / `'Simpan'` | Mode View vs Mode Edit (11 input + dropdown kendaraan + Bottom Sheet Kamera/Galeri), badge Verifikasi & Status Aktif |
| 92 | `DriverReviewsScreen` | `screens/courier/ci_word/profile/driver_reviews_screen.dart` | `driver-reviews.html` | `'Rating & Ulasan'` | Kartu ringkasan rating & distribusi bintang 5–1, 6 filter chip (`Semua`..`Bintang 1`), daftar kartu ulasan, Empty/Error/Loading |
| 93 | `DriverSettingsScreen` | `screens/courier/ci_word/profile/driver_settings_screen.dart` | `driver-settings.html` | `'Pengaturan'` | 4 `Switch` notifikasi/suara/getar/lokasi, Dialog `'Pilih Peta'`, Dialog `'Pilih Bahasa'`, info tentang, tombol & Dialog `'Reset Pengaturan?'` |
| 94 | `DriverHelpScreen` | `screens/courier/ci_word/profile/driver_help_screen.dart` | `driver-help.html` | `'Bantuan & FAQ'` | Hero banner, 8 `ExpansionTile` FAQ kurir, kartu Email & WhatsApp Support |

### 3.5 Courier Earnings & Wallet (21 Halaman)

| # | Class Flutter | File Sumber | Target HTML | Header / AppBar | Dialog / Bottom Sheet / Overlay / State Utama |
|---|---|---|---|---|---|
| 95 | `DriverEarningsScreen` | `screens/courier/ci_word/earnings/driver_earnings_screen.dart` | `driver-earnings.html` | Redirect/render `DompetScreen` | Wrapper tab Pendapatan (`DriverBottomNavigation` tab 2) |
| 96 | `DriverTransactionHistoryScreen` | `screens/courier/ci_word/earnings/driver_transaction_history_screen.dart` | `driver-transaction-history.html` | `'Riwayat Transaksi'` *(Legacy)* | 5 Filter pill (`Semua`, `Pendapatan`, `Penarikan`, `Bulan Ini`, `3 Bulan`), 7 data mock transaksi |
| 97 | `DriverWithdrawScreen` | `screens/courier/ci_word/earnings/driver_withdraw_screen.dart` | `driver-withdraw.html` | `'Tarik Saldo'` *(Legacy)* | Saldo tersedia, kartu rekening BCA, input nominal, info admin Rp 5.000 |
| 98 | `DriverWithdrawConfirmationScreen` | `screens/courier/ci_word/earnings/driver_withdraw_confirmation_screen.dart` | `driver-withdraw-confirmation.html` | `'Konfirmasi'` *(Legacy)* | Ringkasan penarikan, dashed divider, loading overlay `'Memproses Pencairan...'`, tombol Batal/Konfirmasi |
| 99 | `DriverWithdrawSuccessScreen` | `screens/courier/ci_word/earnings/driver_withdraw_success_screen.dart` | `driver-withdraw-success.html` | Tanpa AppBar *(Legacy)* | Ikon check hijau `80px`, kartu ringkasan penarikan, `'Kembali ke Dompet'` |
| 100 | `DompetScreen` | `screens/courier/ci_word/wallet/dompet_screen.dart` | `courier-dompet.html` | Orange Hero `'Dompet Saya'` + Bell badge | Biometric lock state, Frozen banner, `WalletFloatingBalanceCard` (mask toggle, `'Tarik Saldo'`), `WalletDashboardHistoryCard`, Modal Bottom Sheet `WalletNotificationsSheet`, `DriverBottomNavigation` (tab 2) |
| 101 | `RiwayatTransaksiScreen` | `screens/courier/ci_word/wallet/riwayat_transaksi_screen.dart` | `courier-riwayat-transaksi.html` | `'Riwayat Pendapatan'` + Refresh | 4 Filter periode WIB (`Hari Ini`, `Bulan Ini`, `Tahun Ini`, `Tanggal`), Hero oranye + comparison pill, `CourierIncomeCalendarCard` (+ Dialog Bulan/Tahun), `CourierIncomeChartCard` (Bar & Area Line scrubbing), breakdown bulanan, Modal Bottom Sheet filter status + type `ChoiceChip`s |
| 102 | `TransactionDetailScreen` | `screens/courier/ci_word/wallet/transaction_detail_screen.dart` | `courier-transaction-detail.html` | `'Detail Pendapatan'` / `'Detail Penarikan'` | Status banner, info pengiriman, rincian komisi/penarikan, tombol sync in-flight, bottom bar `'Bagikan'` & `'Selesai'` |
| 103 | `CourierWithdrawalV1Screen` | `screens/courier/ci_word/wallet/courier_withdrawal_v1_screen.dart` | `courier-withdrawal-v1.html` | `'Tarik Saldo'` | 4 langkah (Bank/E-Wallet toggle, saved destination chips + `'+ Tujuan Baru'` + Dropdown + Inquiry banner, nominal + quick chips, rincian), Frozen/Disabled banner, `TransactionPinPromptSheet` |
| 104 | `AddBankAccountScreen` | `screens/courier/ci_word/wallet/add_bank_account_screen.dart` | `courier-add-bank-account.html` | `'Tambah Rekening Bank'` | Dropdown bank + `PaymentBrandLogo`, input nomor rekening + Name Inquiry banner, input pemilik + chip verifikasi, Switch `'Jadikan Rekening Utama'` |
| 105 | `AddEwalletAccountScreen` | `screens/courier/ci_word/wallet/add_ewallet_account_screen.dart` | `courier-add-ewallet-account.html` | `'Tambah Akun E-Wallet'` | `ChoiceChip` e-wallet (GoPay/DANA/OVO/ShopeePay/LinkAja), input nomor HP + Name Inquiry, Switch utama |
| 106 | `TarikDanaScreen` | `screens/courier/ci_word/wallet/tarik_dana_screen.dart` | `courier-tarik-dana.html` | `'Tarik Saldo'` *(Legacy DANA)* | Kartu saldo `#FA880F`, input HP DANA + badge `'D'` + preview nama, input nominal + quick chips, Bottom Sheet `'Konfirmasi Penarikan'`, Dialog uncertain |
| 107 | `StatusPenarikanScreen` | `screens/courier/ci_word/wallet/status_penarikan_screen.dart` | `courier-status-penarikan.html` | Tanpa AppBar *(Legacy DANA)* | 3 state (`processing`/`pending`, `success`, `failed`), dashed divider, `'Perbarui Status'`, `'KEMBALI KE DOMPET'` |
| 108 | `DanaLinkingScreen` | `screens/courier/ci_word/wallet/dana_linking_screen.dart` | `courier-dana-linking.html` | `'Hubungkan DANA'` | 4 state (`konfirmasi seamless/normal`, `menunggu otorisasi`, `error`, `sukses`) |
| 109 | `KelolaDanaScreen` | `screens/courier/ci_word/wallet/kelola_dana_screen.dart` | `courier-kelola-dana.html` | `'Kelola DANA'` | Status Terhubung vs Tidak Terhubung, `'Hubungkan Ulang'`/`'Hubungkan DANA'`, Dialog `'Putuskan DANA?'` |
| 110 | `CourierEarningsOverviewScreen` | `screens/courier/ci_word/wallet/courier_earnings_overview_screen.dart` | `courier-earnings-overview.html` | `'Laporan Pendapatan'` | Hero dark card `#111827`, 3 tile saldo, 4 filter periode + `DateRangePicker`, bar chart interaktif, grid metrik 2×2, 2 tab riwayat |
| 111 | `CourierAvailableEarningsScreen` | `screens/courier/ci_word/wallet/courier_available_earnings_screen.dart` | `courier-available-earnings.html` | `'Available Earnings'` | Banner hijau saldo siap payout + list order |
| 112 | `CourierPendingEarningsScreen` | `screens/courier/ci_word/wallet/courier_pending_earnings_screen.dart` | `courier-pending-earnings.html` | `'Pending Earnings'` | Banner amber settlement + list order & jadwal cair |
| 113 | `CourierPayoutHistoryScreen` | `screens/courier/ci_word/wallet/courier_payout_history_screen.dart` | `courier-payout-history.html` | `'Riwayat Payout Kurir'` | Kartu status Auto-Payout + daftar transaksi payout |
| 114 | `CourierPayoutDetailScreen` | `screens/courier/ci_word/wallet/courier_payout_detail_screen.dart` | `courier-payout-detail.html` | `'Detail Payout Kurir'` | Hero card nominal & status, banner failure (jika gagal), log status & daftar order tercakup |
| 115 | `AutoPayoutStatusScreen` | `screens/courier/ci_word/wallet/auto_payout_status_screen.dart` | `courier-auto-payout-status.html` | `'Status Auto-Payout Kurir'` | Banner Eligible (hijau) vs Waiting (amber), checklist persyaratan, tombol `'Atur Rekening Tujuan Payout'` |

---

## 4. Inventaris Reusable Widgets & Komponen (53 File)

- **Navigasi & Shell**: `BottomNavBar` (floating 3-tab Customer), `DriverBottomNavigation` (docked 4-tab Courier)
- **Home Customer**: `HomeHeader`, `SearchBarWidget`, `PickupDropoff`, `ServicesSection`, `CourierBanner`, `OtherFeaturesSection`, `FloatingActiveOrderWidget`, `CompleteProfileSheet`
- **Landing**: `OrangeHeaderPainter`, `WelcomeView`, `LoginView`, `LandingSocialButton`, `LandingActionBox`, `LandingInputField`, `LandingPrimaryButton`
- **History & Profile**: `ShippingCardWidget`, `ProfileHeader` (`_HeaderWavePainter`), `ProfileWalletCard`, `ProfileStatsGrid`, `ProfileNavigationGrid`, `ProfileSettingsList`, `ProfileInviteBanner`, `ProfileLogoutButton`, `ClearCacheDialog`, `TransactionPinPromptSheet`
- **Shipping & Item Info**: `CityCourierVehicleBottomSheet`, `PickupTimeBottomSheet`, `RegionListEmptyState`, `ItemInfoSectionCard`, `PackageDetailsSection`, `WeightQuantitySection`, `DimensionsSection`, `ShippingWeightSection`, `VehicleSelectionSection`, `ItemPhotosSection`, `SaveItemButton`
- **Tracking & Timeline**: `TrackingMapWidget`, `TrackingProgressBar`, `TrackingTimelineWidget`, `TrackingBottomSheet`, `TrackingBottomSheetContent`, `CourierInfoCard`, `CourierReviewSection`, `ShipmentTimelineWidget`
- **Daftar Kurir**: `DaftarKurirColors`, `DaftarKurirTextStyles`, `ScreenLayout`, `StepProgressIndicator`, `PrimaryButton`, `OutlineButton`, `CustomTextField`, `CustomDropdownField`, `DashedBorder`, `DaftarKurirValidators`, `DaftarKurirData`
- **Maps, Traffic & Navigation**: `MapLibreNavigationStyle`, `NavigationMapLibreView`, `NavigationCameraMath`, `NavigationCompassButton`, `NavigationTiltToggleButton`, `NavigationTurnBanner`, `TrafficLayerToggleChip`, `TrafficLegendPill`, `TrafficStatusBanner`, `TrafficRoadInfoCard`, `TrafficIncidentInfoCard`, `TrafficDeliverySummaryCard`, `TrafficMapFloatingControls`, `TrafficSelectionOverlay`, `RouteCongestionAlertCard`, `showRouteAlternativesSheet`, `showRoadIncidentReportSheet`, `MapArrowMarker`
- **Wallet & Payment**: `CityWalletUi` / `CourierWalletUi`, `WalletOrangeBannerBackground`, `WalletFloatingBalanceCard`, `WalletDashboardHistoryCard`, `WalletReceiptPaper`, `WalletReceiptBottomActions`, `WalletHeroIllustration`, `DestinationInquiryStatusBanner`, `WalletTxTile`, `WalletStatusChip`, `WalletErrorState`, `EnvironmentModeBadge`, `PaymentBrandLogo`, `CourierIncomeCalendarCard`, `CourierIncomeChartCard`, `WalletHistoryTile`, `WalletNotificationsSheet`, `PickupRequestNotification`
- **Ikon Vektor Kustom**: `CityCourierCustomIcon` (`44` varian `CourierIconKind`: 36 ikon stiker berwarna + 8 ikon line utility)

---

## 5. Inventaris Aset (`city_courier_html/assets/`)

- **Images (`assets/images/`, 29 file)**: `Banner Gabung Kurir 1.png`, `Banner.png`, `Banner2.png`, `banner3.png`, `Banner4.png`, `Banner_Single_Order.png`, `Bantuan.png`, `Bg.png`, `bg2.png`, `Box.png`, `Cargo.png`, `Cek Ongkir.png`, `Ci-food.png`, `Ci-ride.png`, `Cooming Soon 1.png`, `daftar_banner.jpg`, `dalam_pengembangan.png`, `Dokumen.png`, `Drop Point.png`, `Dropoff.png`, `Gemini_Generated_Image_903fx9903fx9903f.png`, `image.png`, `kuir.png`, `Kurir1.png`, `kurir_avatar_default.png`, `Logo City Courie.png`, `Logo City Courie1.png`, `Logo Login.png`, `Logo Riwayat 1.png`, `Logo Troli Box 1.png`, `Logo_City_Courier.png`, `Logo_City_Courier_master.png`, `Pickup.png`, `Reguler.png`, `Single_Order.png`, `Typhography Slogan.png`, `Typhography_White.png`, `uiri_cropped.png`, `Verifikasi 1.png`. *(Catatan: beberapa file ada di repo asli, hanya aset yang dipakai di Dart yang dirender di layar terkait; seluruh 58 file tetap disalin ke `city_courier_html/assets/`.)*
- **Payment Logos (`assets/images/payment/`, 17 file)**: `alfamart.png`, `bca.png`, `bni.png`, `bri.png`, `bsi.png`, `btn.png`, `cimb.png`, `dana.png`, `danamon.png`, `gopay.png`, `indomaret.png`, `linkaja.png`, `mandiri.png`, `ovo.png`, `permata.png`, `qris.png`, `shopeepay.png`.
- **Icons (`assets/icons/`, 4 file)**: `Dropoff.png`, `Kurir.png`, `Panah.png`, `Pickup.png`.
- **Illustrations (`assets/illustrations/`, 4 file)**: `icons8-dining-room-48.png`, `icons8-document.gif`, `icons8-product.gif`, `icons8-truck.gif`.
- **Fonts (`assets/fonts/`, 4 file)**: `fonnts.com-Maison_Neue_Bold.ttf`, `Book.ttf`, `Light.ttf`, `Mono.ttf` (plus system Roboto & Plus Jakarta Sans).
