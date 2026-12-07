# Laporan Akhir Konversi Flutter ke HTML5 — City Courier

Dokumen ini merangkum hasil konversi lengkap antarmuka pengguna (UI/UX) dan alur interaktif aplikasi mobile **City Courier** dari Flutter/Dart menjadi aplikasi web HTML5, CSS3, dan JavaScript modular pada viewport utama `390 px` di dalam direktori `city_courier_html/`. Source code Flutter asli tidak diubah, dipindahkan, maupun dihapus.

---

## 1. Ringkasan Kuantitatif Konversi

| Metrik | Jumlah | Lokasi Output |
| :--- | :---: | :--- |
| **Total Halaman Flutter Ditemukan** | **115** | Mengacu pada [page-inventory.md](file:///c:/Sidang%20Akhir%20Andrew/CityCourier-App/city_courier_html/documentation/page-inventory.md) |
| **Total Halaman Customer Dikonversi** | **71** (+ 1 launcher) | `city_courier_html/customer/pages/` & [customer/index.html](file:///c:/Sidang%20Akhir%20Andrew/CityCourier-App/city_courier_html/customer/index.html) |
| **Total Halaman Courier Dikonversi** | **44** (+ 1 launcher) | `city_courier_html/courier/pages/` & [courier/index.html](file:///c:/Sidang%20Akhir%20Andrew/CityCourier-App/city_courier_html/courier/index.html) |
| **Total Halaman HTML Keseluruhan** | **118** | `115` halaman layar + `3` launcher (`index.html`, `customer/index.html`, `courier/index.html`) |
| **Total Modul Komponen Reusable** | **12** modul JS (+ 3 CSS & 3 script inti = 18 file pendukung) | `shared/components/`, `customer/components/`, `courier/components/`, `shared/styles/`, `shared/scripts/` |
| **Total Aset Proyek Tersalin** | **68** file | `city_courier_html/assets/` (`fonts`: 4, `icons`: 4, `illustrations`: 4, `images`: 56) |
| **Daftar Halaman Belum Selesai** | **0** | Seluruh 115 layar selesai dibuat (termasuk 3 halaman redirect parameterisasi) |

---

## 2. Daftar Modul Komponen & Utilitas yang Dibuat

### A. Shared Design System, Core Scripts & Reusable Components
- **Styles (`3` file)**:
  - `shared/styles/design-tokens.css` — Token warna (`#EC5B13`, `#FF5A00`, surface, status chips), tipografi `Roboto`, radius, elevasi shadow, dan variabel viewport `390px`.
  - `shared/styles/base.css` — Frame viewport `.cc-stage` / `.cc-app`, Material `.cc-appbar`, `.cc-scroll`, `.cc-btn`, `.cc-input-wrap`, `.cc-chip`, toggle switch `.cc-switch`.
  - `shared/styles/overlays.css` — Dialog konfirmasi, modal bottom sheet, keypad PIN transaksi 6 digit, dan snackbar `.cc-snackbar`.
- **Core Scripts (`3` file)**:
  - `shared/scripts/formatters.js` — Formatter Rupiah (`CCFormat`), masking nomor HP, konfigurasi 5 armada kendaraan (`VEHICLES`: Motor, Mobil, Pickup Truck, Box Truck, Large Truck), kalkulator berat volumetrik `(P×L×T)/6000` & tarif.
  - `shared/scripts/mock-state.js` — State simulasi berbasis `localStorage` (`CCState`) untuk profil pengguna, daftar alamat, `pickupDraft`, `dropoffDraft`, `activeOrder`, `customerWallet`, `courierWallet`, dan pendaftaran kurir (`[Demo UI]`).
  - `shared/scripts/navigation.js` — Routing client-side (`CCNav.go`, `CCNav.back`), dukungan query parameter, dan simulasi aksi eksternal WhatsApp (`[Demo UI]`).
- **Shared Components (`7` file)**:
  - `shared/components/app-shell.js` — Panel inspeksi desktop `.cc-dev-rail` di luar bingkai 390 px (pengalih state UI & tautan cepat lintas layar).
  - `shared/components/icons.js` — Ikon custom status pengiriman, pin peta, shield keamanan, dompet, dan rendering logo kanal pembayaran (`renderPaymentLogo` untuk QRIS, OVO, DANA, GoPay, ShopeePay, LinkAja, BCA, Mandiri, BNI, BRI, Visa, Mastercard, dll.).
  - `shared/components/maps-helper.js` — Integrasi peta Leaflet/OpenStreetMap (`CCMaps.createMap`) beserta fallback peta vektor SVG offline agar tampilan peta tetap utuh tanpa koneksi tile server.
  - `shared/components/overlays.js` — Komponen `CCToast`, `CCDialog` (`confirm`, `clearCache`, `photoLightbox`), dan `CCSheet` (`open`, `pinPrompt`, `vehiclePicker`, `pickupTime`).
  - `shared/components/shipping-card.js` — Kartu riwayat pengiriman dan bagian ulasan (`CCWidgets`).
  - `shared/components/timeline.js` — Komponen timeline pelacakan status pengiriman.
  - `shared/components/traffic-overlays.js` — Bottom sheet alternatif rute dan pelaporan insiden lalu lintas (`CCTraffic`).

### B. Customer & Courier Components (`5` file)
- `customer/components/bottom-nav.js` — Navigasi bawah 3 tab Customer (`Home`, `Riwayat`, `Profile`).
- `customer/components/daftar-kurir-ui.js` — Komponen alur 14 tahap pendaftaran mitra kurir.
- `customer/components/wallet-ui.js` — Kartu saldo City Wallet, toggle visibilitas saldo (`[data-wallet-eye]`), dan baris transaksi.
- `courier/components/driver-bottom-nav.js` — Navigasi bawah 4 tab Courier (`Beranda`, `Shipment`, `Pendapatan`, `Profile`) & popup permintaan jemput masuk.
- `courier/components/courier-charts.js` — Grafik pendapatan harian/mingguan kurir dan kalender pemasukan.

---

## 3. Ringkasan Cakupan Halaman

- **Customer (`71` layar)**:
  - Entry, Auth, Shared & Maps (`8`): `home.html`, `landing.html`, `complete-profile.html`, `help.html`, `feature-under-development.html`, `address-search.html`, `location-picker.html`, `drop-point-picker.html`.
  - Cek Ongkir & Dropoff (`6`): `cek-ongkir.html`, `estimation-result.html`, `dropoff.html`, `dropoff-service-selection.html`, `drop-point.html`, `drop-point-detail.html`.
  - Pengiriman Pickup, Wilayah & Pembayaran (`17`): `pickup.html`, `select-sender.html`, `add-sender.html`, `select-region.html`, `select-regency.html`, `select-district.html`, `select-subdistrict.html`, `item-info.html`, `select-service.html`, `select-courier.html`, `confirmation.html`, `payment-method.html`, `payment-direct-confirmation.html`, `payment-va-confirmation.html`, `payment-ewallet-confirmation.html`, `payment-hosted.html`, `payment-credit-card-confirmation.html`.
  - Tracking, Scanner & Riwayat (`7`): `tracking.html`, `tracking-detail.html`, `barcode-scanner.html`, `scanner-guide.html`, `shipping-history.html`, `shipment-status-list.html`, `unpaid-list.html`.
  - Profil & Keamanan (`7`): `profile.html`, `edit-profile.html`, `favorite-address.html`, `account-security.html`, `security-pin.html`, `security-phone.html`, `security-devices.html`.
  - Pendaftaran Mitra Kurir (`14`): `daftar-kurir-{informasi,kriteria,nomor-hp,verifikasi-otp,pilih-area,pilih-kendaraan,data-diri,data-kendaraan,upload-dokumen,verifikasi-ktp,foto-wajah,review,persetujuan,status}.html`.
  - City Wallet Customer (`12`): `wallet-{dashboard,topup-amount,topup-method,topup-instruction,topup-status,payment-confirmation,transactions,transaction-detail,withdrawal,withdrawal-status,payout-destinations,refund}.html`.
- **Courier (`44` layar)**:
  - Home, Manajemen Shipment, Navigasi & Delivery POD (`18`): `driver-home.html`, `driver-shipment.html`, `driver-detail-shipment.html`, `driver-order-detail.html`, `driver-start-pickup.html`, `driver-delivery-flow.html`, `driver-navigation.html`, `driver-navigation-pickup.html` (redirect ke `driver-navigation.html?phase=pickup`), `driver-navigation-delivery.html` (redirect ke `driver-navigation.html?phase=delivery`), `courier-navigation.html`, `driver-at-delivery.html`, `driver-photo-capture.html`, `driver-confirm.html`, `driver-delivery-confirmation.html`, `driver-delivery-in-progress.html`, `driver-complete.html`, `driver-delivery-complete.html`, `driver-delivery-summary.html`.
  - Profil Kurir, Pendapatan & Dompet (`26`): `driver-profile.html`, `driver-account-info.html`, `driver-reviews.html`, `driver-settings.html`, `driver-help.html`, `driver-earnings.html` (redirect ke `courier-dompet.html`), `driver-transaction-history.html`, `driver-withdraw.html`, `driver-withdraw-confirmation.html`, `driver-withdraw-success.html`, `courier-dompet.html`, `courier-riwayat-transaksi.html`, `courier-transaction-detail.html`, `courier-withdrawal-v1.html`, `courier-add-bank-account.html`, `courier-add-ewallet-account.html`, `courier-tarik-dana.html`, `courier-status-penarikan.html`, `courier-dana-linking.html`, `courier-kelola-dana.html`, `courier-earnings-overview.html`, `courier-available-earnings.html`, `courier-pending-earnings.html`, `courier-payout-history.html`, `courier-payout-detail.html`, `courier-auto-payout-status.html`.

---

## 4. Hasil Validasi Browser (`390×844`) & Interaksi yang Berhasil

Validasi dijalankan pada Chromium melalui Playwright MCP menggunakan server statis lokal (`http://127.0.0.1:8765`, dihentikan setelah validasi selesai) dengan viewport utama `390×844`:

### A. Hasil Audit Otomatis Seluruh 115 Layar
1. **Total Layar Diuji**: `115` (`71` Customer + `44` Courier; 3 layar redirect meta-refresh dievaluasi pada target render masing-masing).
2. **Layar Kosong (`innerText < 20` karakter)**: `0`
3. **Horizontal Overflow (`scrollWidth > 391 px` pada viewport 390 px)**: `0`
4. **Broken Image (`!img.complete || naturalWidth === 0`)**: `0`
5. **Teks `undefined` / `NaN` di DOM**: `0`
6. **Uncaught Runtime JS / Resource Lokal Error**: `0`
7. **Lulus Seluruh Pemeriksaan**: **115 / 115**

### B. Interaksi UI yang Diverifikasi Langsung
- **Kalkulator Cek Ongkir (`cek-ongkir.html` → `estimation-result.html`)**: Pengisian dimensi `60 × 40 × 30 cm` menghitung berat volume real-time menjadi `12.00 Kg`, dan tombol `Cek Ongkir` menavigasi dengan parameter rute & berat yang sesuai.
- **Request Pickup & Bottom Sheets (`pickup.html`)**: Pengaktifan jadwal custom, pembukaan bottom sheet `CCSheet.pickupTime` (`03:00 PM`), pembukaan bottom sheet pemilihan armada `CCSheet.vehiclePicker`, pembaruan kartu menjadi `City Courier Mobil` / `City Courier Box Truck`, dan tampilnya toast konfirmasi `.cc-snackbar`.
- **Checkout & Accordion Pembayaran (`payment-method.html` → `payment-va-confirmation.html`)**: Expand/collapse grup `E-Wallet`, `Virtual Account`, `QRIS`, logo kanal pembayaran (`ovo.png`, `dana.png`, `gopay.png`, `shopeepay.png`, `linkaja.png`), pemilihan radio bank `BCA`, dan navigasi tombol `Bayar Sekarang`.
- **Beranda Kurir & Popup Pesanan (`driver-home.html` → `driver-shipment.html` → `driver-detail-shipment.html`)**: Pemicu popup `+ Order Popup` menampilkan dialog `Permintaan Jemput Baru`, tombol tutup/tolak berfungsi, navigasi bawah ke `Shipment`, peralihan tab status (`Semua`, `Pesanan Baru`, `Dalam Proses`, `Selesai`), serta pembukaan detail resi.
- **Navigasi Peta Kurir (`driver-navigation.html` & `driver-navigation-pickup.html`)**: Peta turn-by-turn, redirect mode pickup, dan layer rute lalu lintas berjalan tanpa error JavaScript.
- **Dompet Kurir (`courier-dompet.html`)**: Toggle sensor saldo (`[data-wallet-eye]`) mengubah nominal menjadi `Rp ••••••`.

### C. Temuan Bug selama Validasi yang Sudah Diperbaiki
1. Perbaikan sinkronisasi skema properti `pickupDraft` / `dropoffDraft` antara `mock-state.js`, `pickup.html`, `dropoff.html`, `item-info.html`, dan `select-courier.html` (termasuk penggantian `maxWeightKg` / `dimText` ke `maxWeight` / dimensi `maxLength×maxWidth×maxHeight`, serta pendeteksian `exceedsMotor` dari `CCFormat.detectVehicle`).
2. Penambahan properti kompatibilitas `vehicleId`, `spec`, dan `formattedTime` pada callback `CCSheet.vehiclePicker` & `CCSheet.pickupTime` di `shared/components/overlays.js`.
3. Perbaikan urutan `render()` sebelum `CCToast.show(...)` pada callback pemilihan armada di `pickup.html` agar snackbar tidak tertimpa saat DOM dirender ulang.
4. Penambahan `min-width: 0; width: 100%;` pada `.cc-input-wrap input/textarea/select` di `base.css` (memperbaiki overflow `402px` pada `complete-profile.html`) serta pembungkus `overflow:hidden` untuk dekorasi radial pada `feature-under-development.html` (memperbaiki `scrollWidth` `450px` → `390px`).
5. Pengamanan indeks polyline segmen lalu lintas di `shared/components/maps-helper.js` agar aman pada rute dengan 2–3 titik koordinat (menghilangkan `Script error.` pada `driver-navigation.html` & `courier-navigation.html`) serta dukungan koordinat marker `{ lat, lng }`.

---

## 5. Kendala Konversi & Catatan Simulasi (`[Demo UI]`)

1. **Integrasi Backend & Payment Gateway**: Seluruh pemanggilan REST API Laravel, RajaOngkir, Midtrans/DANA, dan autentikasi Google OAuth digantikan dengan simulasi klien (`localStorage` via `CCState`) yang ditandai `[Demo UI]`. Tidak ada integrasi server live dan tidak ada data sensitif/kredensial `.env` yang digunakan.
2. **Fitur Native Perangkat**: Kamera pemindai barcode (`barcode-scanner.html`), kamera POD (`driver-photo-capture.html`), kompas/GPS langsung, peluncuran WhatsApp eksternal, serta unduh file bukti disimulasikan melalui interaksi UI web (dialog/bottom sheet preview dan foto sampel).
3. **Dependensi CDN Eksternal (`Google Fonts`, `Material Icons`, `Font Awesome`, `Leaflet` / `OpenStreetMap`)**: Halaman HTML memuat font `Roboto`, `Material Icons`, dan library peta `Leaflet` melalui CDN serta menyediakan fallback peta vektor SVG di `maps-helper.js` apabila tile peta eksternal tidak dapat dimuat atau dibuka offline.
4. **Halaman Wrapper Redirect (`3` file)**: `driver-navigation-pickup.html`, `driver-navigation-delivery.html`, dan `driver-earnings.html` berfungsi sebagai halaman pembuka berparameter (`<meta http-equiv="refresh">`) menuju halaman kanonik terkait; saat dibuka di browser standar otomatis meneruskan ke tampilan lengkapnya.

---

> Catatan: Seluruh tahapan audit, konversi HTML5/CSS/JS, dan validasi browser `390 px` telah selesai. Belum ada proses Figma yang dimulai sesuai instruksi.
