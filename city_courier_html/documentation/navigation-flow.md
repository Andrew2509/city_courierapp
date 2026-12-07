# Alur Navigasi & Routing — City Courier (Customer & Courier)

> **Catatan Arsitektur**: Aplikasi Flutter City Courier menggunakan `MaterialPageRoute` (imperatif `Navigator.push`, `pushReplacement`, `pushAndRemoveUntil`, `pop`) serta `AuthGuard.runWithAuth` / `AuthGuard.guardScreen` untuk membatasi fitur yang memerlukan sesi login. Di versi HTML, seluruh navigasi antarhalaman bekerja melalui tautan & `CCNav.go()` dengan riwayat kembali dan state UI lokal (`localStorage`) yang ditandai sebagai mock/demo interaktif.

---

## 1. Alur Entry, Auth & Switching Role

```mermaid
flowchart TD
    Home[HomeScreen - home.html] -->|Biometric Locked| BioLock[Biometric Lock Overlay]
    Home -->|Profil belum lengkap| Complete[CompleteProfileScreen - complete-profile.html]
    Home -->|AuthGuard Guest -> OK| Landing[LandingScreen - landing.html]
    Landing -->|Welcome: Google / HP -> OTP| Complete
    Landing -->|Login Berhasil & Lengkap| Home
    Landing -->|Shortcut Lacak| Tracking[TrackingScreen - tracking.html]
    Landing -->|Shortcut Tarif| Ongkir[CekOngkirScreen - cek-ongkir.html]
    Landing -->|Shortcut Bantuan| Help[HelpScreen - help.html]

    Profile[ProfileScreen - profile.html] -->|Switch Akun Kurir / Banner Verified| DriverProfile[DriverProfileScreen - driver-profile.html]
    DriverProfile -->|Switch Akun Personal| Profile
    Home -->|Banner Daftar Kurir Verified| DriverHome[DriverHomeScreen - driver-home.html]
    Home -->|Banner Daftar Kurir Belum Terdaftar| RegInfo[InformasiPendaftaranScreen - daftar-kurir-informasi.html]
```

---

## 2. Alur Customer

### 2.1 Bottom Navigation Customer (`BottomNavBar`)
- **Tab 0 (`Home`)**: `home.html` (`pushAndRemoveUntil`)
- **Tab 1 (`Riwayat`)**: `shipping-history.html` (via `AuthGuard`)
- **Tab 2 (`Profile`)**: `profile.html` (via `AuthGuard`)

### 2.2 Alur Pickup & Pengiriman (`PickupScreen`)
1. `home.html` (Kartu `Pickup` atau layanan `Reguler`/`Dokumen`/`Cargo`) → `pickup.html`
2. Dari `pickup.html`:
   - Kartu Pengirim / Penerima → `select-sender.html` → (`+`) `add-sender.html` → (`Pilih dari Peta`) `location-picker.html` atau (`Pilih Wilayah Manual`) `select-region.html` → `select-regency.html` → `select-district.html` → `select-subdistrict.html`
   - Kartu Jadwal Khusus → Bottom Sheet `PickupTimeBottomSheet` (3-wheel 12 jam)
   - Kartu Informasi Barang → `item-info.html` (Dokumen/Barang, Berat/P×L×T, Bottom Sheet 5 Armada, Foto 0–3) → kembali memicu Bottom Sheet `CityCourierVehicleBottomSheet`
   - Tombol `Selanjutnya` → `confirmation.html`
3. Dari `confirmation.html` → `payment-method.html`:
   - `City Wallet` (+ Biometrik / `TransactionPinPromptSheet`) → `wallet-payment-confirmation.html` → `tracking-detail.html` / `home.html`
   - `COD` / `TUNAI` → `payment-direct-confirmation.html` → `tracking-detail.html` / `home.html`
   - `Virtual Account` → `payment-va-confirmation.html`
   - `E-Wallet` / `QRIS` → `payment-ewallet-confirmation.html`
   - `Redirect Checkout` → `payment-hosted.html`
   - *(Legacy / Stub)*: `select-service.html` → `select-courier.html`; `payment-credit-card-confirmation.html`

### 2.3 Alur Dropoff & Drop Point
- `home.html` (`Dropoff`) → `dropoff.html`:
  - Pengirim/Penerima → `select-sender.html`
  - Pilih Drop Point → `drop-point.html` (`selectionMode: true`) → Detail `drop-point-detail.html`
  - Info Barang → `item-info.html`
  - Pilih Layanan → `dropoff-service-selection.html`
  - `Selanjutnya` → `confirmation.html` (`isDropoff: true`) → `payment-method.html`
- `home.html` (`Fitur Lainnya: Drop Point`) → `drop-point.html` → `drop-point-detail.html`
- `home.html` (`Fitur Lainnya: Cek Ongkir`) → `cek-ongkir.html` → (`location-picker.html`) → `estimation-result.html` → (`Pesan Sekarang`) `pickup.html`
- `home.html` (`Ci-Food` / `Ci-Ride`) → `feature-under-development.html`

### 2.4 Alur Tracking & Riwayat Customer
- `home.html` (Search Resi / Floating Active Order Card) → `tracking.html` / `tracking-detail.html`
- `tracking.html`: QR Scan → `barcode-scanner.html` → `tracking-detail.html`; `'Panduan'` → `scanner-guide.html`
- `profile.html` (`Lacak Pesanan`):
  - `Belum Bayar` → `unpaid-list.html` → `payment-va-confirmation.html` / `payment-ewallet-confirmation.html` / `payment-method.html`
  - `Dikonfirmasi`, `Diambil`, `Perjalanan`, `Terkirim`, `Batal` → `shipment-status-list.html` → `tracking-detail.html` (atau Bottom Sheet detail fallback)
- `shipping-history.html` → `tracking-detail.html`

### 2.5 Alur Profile, Keamanan Akun & Customer Wallet
- `profile.html` → `edit-profile.html` → `location-picker.html`
- `profile.html` → `favorite-address.html` → `add-sender.html`
- `profile.html` → `account-security.html` ↔ sub-screens: `security-pin.html`, `security-phone.html`, `security-devices.html`
- `profile.html` → `help.html`
- `profile.html` / `wallet-dashboard.html`:
  - `Top Up` → `wallet-topup-amount.html` (atau `wallet-topup-method.html`) → `wallet-topup-instruction.html` → `wallet-topup-status.html`
  - `Tarik Dana` → `wallet-withdrawal.html` → `wallet-withdrawal-status.html`
  - `Rekening & E-Wallet` (dari manajemen tujuan) → `wallet-payout-destinations.html`
  - `Refund` → `wallet-refund.html`
  - `Riwayat` → `wallet-transactions.html` → `wallet-transaction-detail.html`

### 2.6 Alur Pendaftaran Mitra Kurir (`daftar_kurir`)
`daftar-kurir-informasi.html` → `daftar-kurir-kriteria.html` → `daftar-kurir-nomor-hp.html` → `daftar-kurir-verifikasi-otp.html` → `daftar-kurir-pilih-area.html` → `daftar-kurir-pilih-kendaraan.html` → `daftar-kurir-data-diri.html` → `daftar-kurir-data-kendaraan.html` → `daftar-kurir-upload-dokumen.html` (↔ `daftar-kurir-verifikasi-ktp.html`) → `daftar-kurir-foto-wajah.html` → `daftar-kurir-review.html` → `daftar-kurir-persetujuan.html` → `daftar-kurir-status.html`

---

## 3. Alur Courier

### 3.1 Bottom Navigation Courier (`DriverBottomNavigation`)
- **Tab 0 (`Beranda`)**: `driver-home.html`
- **Tab 1 (`Shipment`)**: `driver-shipment.html`
- **Tab 2 (`Pendapatan`)**: `courier-dompet.html` (`driver-earnings.html` redirects/renders `DompetScreen`)
- **Tab 3 (`Profile`)**: `driver-profile.html`

### 3.2 Alur Order, Delivery & Navigasi Kurir
```mermaid
flowchart LR
    Home[driver-home.html] -->|Lihat Detail / Terima| Detail[driver-detail-shipment.html]
    Home -->|Navigasi / Order Aktif| Nav[driver-navigation.html]
    Ship[driver-shipment.html] -->|Rincian| Detail
    Ship -->|Mulai / Lanjutkan| Flow[driver-delivery-flow.html]
    Detail -->|Mulai Pickup| Flow
    Detail -->|Navigasi| Nav
    StartPickup[driver-start-pickup.html] -->|Navigasi| Nav
    StartPickup -->|Sudah Tiba| Flow
    Nav -->|Tiba Pickup| Flow
    Nav -->|Tiba Delivery| AtDeliv[driver-at-delivery.html]
    Flow -->|Foto Bukti Pickup| Photo[driver-photo-capture.html]
    Flow -->|Arrived -> POD| Confirm[driver-confirm.html]
    Confirm -->|Kamera| Photo
    Confirm -->|Konfirmasi| Complete[driver-complete.html]
    Complete -->|Ke Beranda| Home
    Complete -->|Lihat Riwayat| Ship
    AtDeliv -->|Konfirmasi Diterima| LegacyComplete[driver-delivery-complete.html]
```
- Layar alternatif / legacy delivery & navigasi yang juga tersedia penuh: `driver-navigation-pickup.html`, `driver-navigation-delivery.html`, `courier-navigation.html`, `driver-order-detail.html`, `driver-delivery-in-progress.html`, `driver-delivery-confirmation.html`, `driver-delivery-summary.html`.

### 3.3 Alur Profile, Pendapatan & Wallet Kurir
- `driver-profile.html` → `driver-account-info.html`, `driver-reviews.html`, `driver-settings.html`, `driver-help.html`, `account-security.html`
- `courier-dompet.html`:
  - `Tarik Saldo` → `courier-withdrawal-v1.html`
  - `Lihat Semua` → `courier-riwayat-transaksi.html` → `courier-transaction-detail.html`
  - Manajemen Tujuan & Payout v1: `courier-add-bank-account.html`, `courier-add-ewallet-account.html`, `courier-earnings-overview.html`, `courier-available-earnings.html`, `courier-pending-earnings.html`, `courier-payout-history.html` → `courier-payout-detail.html`, `courier-auto-payout-status.html`
  - Alur DANA & Earnings Legacy: `courier-dana-linking.html`, `courier-kelola-dana.html`, `courier-tarik-dana.html` → `courier-status-penarikan.html`, `driver-transaction-history.html`, `driver-withdraw.html` → `driver-withdraw-confirmation.html` → `driver-withdraw-success.html`
