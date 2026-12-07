# Laporan Penyelarasan 1:1 Flutter (Dart) ke HTML & Validasi Viewport 390×844 — City Courier

**Tanggal**: 7 Desember 2026  
**Sumber Asli Flutter**: `lib/` (tidak dimodifikasi; timestamp terbaru pada `lib/`: `2026-12-07 05:51:25`)  
**Output HTML**: `city_courier_html/` (**71 halaman Customer** + **44 halaman Courier** = **115 layar**; **14 komponen JS modular**; **68 file aset**)

---

## 1. Ringkasan Eksekutif

Seluruh **115 layar HTML** aplikasi City Courier telah diselaraskan **1:1** terhadap kode sumber Flutter/Dart (`lib/`), mencakup seluruh struktur layout, warna, tipografi `Roboto` / `Plus Jakarta Sans`, spacing, radius, bayangan, bottom navigation, bottom sheet, dialog, dan state UI (normal, empty, error, frozen, biometric, processing, failed).

---

## 2. Perubahan Kunci Penyelarasan & Perbaikan Validasi Chromium (`390×844`)

1. **Penyelarasan Layar Courier Wallet, Pendapatan & Dompet (`#95`, `#100`, `#106`–`#115`)**:
   - **`courier/components/driver-dompet-view.js`**, **`courier-dompet.html`**, dan **`driver-earnings.html`**: mengekstrak view `DompetScreen` 1:1 dengan parameter `Dana tertahan = pending + reserved`, `Total saldo = available + pending`, opsi `canPop` header, state `biometric`/`frozen`/`empty`/`error`, dan mengganti stub `<meta refresh>` pada `driver-earnings.html` menjadi render penuh `DompetScreen`.
   - **`courier-tarik-dana.html`**: header bersih tanpa badge legacy, kartu `#FA880F`, kolom opsional pemilik DANA, prefix `'Rp '`, chip cepat `'Tarik semua'`, rincian biaya, dan security note `lock`.
   - **`courier-status-penarikan.html`**: kartu putih `rounded-16` berbingkai `#E8E8E8`, nominal `#004AC6`, garis putus-putus, tombol `'Perbarui Status'` di dalam state processing, dan tombol bawah `'KEMBALI KE DOMPET'`.
   - **`courier-dana-linking.html` & `courier-kelola-dana.html`**: ikon teal `#006A61`, pill mode binding, state `confirm`/`waiting`/`error`/`success`, serta kartu status koneksi & tombol aksi terpisah.
   - **`courier-earnings-overview.html`**: hero gelap `#111827 -> #1F2937` (`Komisi 20%`, metrik `Hari Ini | Minggu Ini | Bulan Ini`), 3 kartu pemisahan saldo (`Saldo Tersedia`, `Diproses Tarik`, `Settlement`), filter periode horizontal, bar chart `#FF5A00` / `#0095FC`, grid statistik 2×2, rincian kotor/komisi/bersih, serta tab riwayat `#111827`.
   - **`courier-available-earnings.html`, `courier-pending-earnings.html`, `courier-payout-history.html`, `courier-payout-detail.html`, `courier-auto-payout-status.html`**: diselaraskan 1:1 ke banner warna semantik, daftar kartu `ListTile` + badge status, badge lingkungan mode, dan checklist persyaratan auto-payout.
2. **Perbaikan Temuan Audit Chromium DOM & Viewport `390×844`**:
   - **`customer/pages/home.html`**: memperbaiki trailing `+` (`SyntaxError: Unexpected token ')'`) sehingga `HomeScreen` merender penuh.
   - **`customer/pages/drop-point-picker.html`**: menambahkan `id="appRoot"` pada `<main class="cc-app cc-app--white">`.
   - **`customer/pages/daftar-kurir-data-diri.html` & `customer/pages/item-info.html`**: mengganti grid `1fr` menjadi `minmax(0, 1fr)` dengan `min-width: 0; width: 0` pada `<input>` agar field tanggal lahir (`#inpBd`) dan dimensi (`#inpL`, `#inpT`) tidak meluber melewati `390px`.
   - **`customer/pages/wallet-transactions.html`**: menambahkan kelas `cc-hscroll` pada bar filter horizontal.
   - **`edit-profile.html`, `driver-settings.html`, `courier-tarik-dana.html`**: mengganti ligatur `lock_outline`/`info_outline` yang gagal terligasi di varian Outlined/Round menjadi `lock`/`info`.
   - **`shared/components/maps-helper.js`**: menambahkan isolasi stacking context `.leaflet-container { z-index: 1 !important; isolation: isolate; }` agar tombol melayang, banner lalu lintas, FAB navigasi, dan bottom sheet di layar peta (`tracking-detail.html`, `driver-detail-shipment.html`, `driver-start-pickup.html`, `drop-point-picker.html`, `driver-delivery-flow.html`, dll.) tampil di atas tile peta OpenStreetMap.

---

## 3. Hasil Audit Akhir Chromium `390×844` (Seluruh 115 Layar)

| Kriteria Pemeriksaan | Hasil Akhir |
| --- | --- |
| Total Halaman Diuji | **115 / 115** (71 Customer + 44 Courier) |
| Gambar Rusak (`brokenImgs`) | **0 halaman** |
| Ligatur Material Icons Gagal (`badIcons`) | **0 halaman** |
| Kontrol Melewati Batas 390px (`outsetBtns`) | **0 halaman** |
| Horizontal Overflow (`hOverflow`) | **0 halaman** |
| Halaman Kosong / Gagal Render (`blankPages`) | **0 halaman** |
| Kebocoran Chrome Frame (`shellLeak`) | **0 halaman** |
| Error Konsol JavaScript (`consoleErrors`) | **0 error** *(catatan: Chromium mencatat 1 permintaan bawaan `/favicon.ico` 404 pada host uji lokal saat membuka halaman pertama)* |
