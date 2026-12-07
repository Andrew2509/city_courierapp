# Laporan Konversi HTML ke Figma Design — City Courier (Customer & Courier)

**Tanggal**: 7 Desember 2026  
**Sumber HTML**: `city_courier_html/` (115 layar tervalidasi Chromium, viewport `390×844 px`)  
**File Figma Target**: [**CITY COURIER – COMPLETE UI/UX DESIGN**](https://www.figma.com/design/WliYHwesyOdehj29z1eUou) (`fileKey: WliYHwesyOdehj29z1eUou`)

---

## 1. Ringkasan Eksekutif

Seluruh **115 layar HTML** yang telah diselaraskan 1:1 terhadap Flutter/Dart (`city_courier_html/`) berhasil disinkronkan ulang ke Figma Design ke dalam **28 halaman**, lengkap dengan Foundations & Design System (`Colors`, `Typography`, `Spacing & Layout`, `Icons & Assets`, `Components Library`), seluruh **71 frame Customer** dan **44 frame Courier** berukuran tepat `390×844 px`, `User Flow`, serta `Interactive Prototype` (`3:28`) dengan alur **Customer** dan **Courier** yang terpisah bersih.

| Metrik Laporan (Bagian 8) | Hasil Terverifikasi |
| --- | --- |
| **1. Link File Figma** | https://www.figma.com/design/WliYHwesyOdehj29z1eUou |
| **2. Jumlah Frame Customer** | **71 frame** (`390×844 px`, Halaman `3:8`–`3:17`, 0 frame salah ukuran) |
| **3. Jumlah Frame Courier** | **44 frame** (`390×844 px`, Halaman `3:18`–`3:26`, 0 frame salah ukuran) |
| **4. Jumlah Komponen Reusable** | **16 Component Sets (85 Variants)** di `Components Library` (`3:7`) + **45 Vector Icon Components** di `Icons & Assets` (`3:6`) |
| **5. Jumlah Halaman Design System** | **7 halaman** (`Cover & Overview`, `Design System`, `Colors`, `Typography`, `Spacing & Layout`, `Icons & Assets`, `Components Library`) |
| **6. Jumlah Prototype Flow** | **2 flow terpisah** (`Customer App Flow` mulai di `C01_Landing` / `330:2` & `Courier App Flow` mulai di `K01_DriverHome` / `331:8`) dengan **135 reaksi `ON_CLICK`** aktif (`0` broken destination, `0` cross-flow leak) |
| **7. Halaman yang Berhasil Dikonversi** | **28 / 28 halaman Figma** & **115 / 115 layar HTML** (71 Customer + 44 Courier) |
| **8. Halaman yang Belum Berhasil** | **0** |

---

## 2. Daftar Lengkap 28 Halaman Figma

### A. Foundations, Design System, Assets & Library (7 Halaman)
1. `Cover & Overview` (`0:1`): Hero Overview & Figma Spec Card
2. `Design System` (`3:2`): Arsitektur Token & Elevation Matrix
3. `Colors` (`3:3`): Swatches Primitive & Semantic Color Variables
4. `Typography` (`3:4`): Skala Roboto & `Roboto Mono`
5. `Spacing & Layout` (`3:5`): Token spacing, radii, dan blueprint Scaffold `390×844`
6. `Icons & Assets` (`3:6`): Aset gambar asli + **45** Vector Icon Components
7. `Components Library` (`3:7`): **16** Component Sets / **85** Variants reusable

### B. Customer Screens — 71 Frame `390×844` (10 Halaman Kategori)
8. `Customer Authentication` (`3:8`): **2 frame** — `landing` (`162:2`), `complete-profile` (`163:2`)
9. `Customer Dashboard` (`3:9`): **5 frame** — `home` (`281:2`), `cek-ongkir` (`282:2`), `estimation-result` (`283:2`), `drop-point` (`284:2`), `drop-point-detail` (`285:2`)
10. `Customer Request Pickup` (`3:10`): **12 frame** — `pickup` (`169:2`) .. `select-subdistrict` (`180:2`)
11. `Customer Shipping` (`3:11`): **8 frame** — `confirmation` (`286:2`) .. `unpaid-list` (`293:2`)
12. `Customer Tracking` (`3:12`): **7 frame** — `tracking` (`294:2`) .. `drop-point-picker` (`300:2`)
13. `Customer Wallet` (`3:13`): **6 frame** — `wallet-dashboard` (`196:2`) .. `wallet-payout-destinations` (`201:2`)
14. `Customer Transactions` (`3:14`): **8 frame** — `shipping-history` (`202:2`) .. `wallet-refund` (`209:2`)
15. `Customer Profile` (`3:15`): **3 frame** — `profile` (`210:2`), `edit-profile` (`211:2`), `favorite-address` (`212:2`)
16. `Customer Settings` (`3:16`): **6 frame** — `account-security` (`213:2`) .. `feature-under-development` (`218:2`)
17. `Customer Other Screens` (`3:17`): **14 frame** — `daftar-kurir-informasi` (`219:2`) .. `daftar-kurir-status` (`233:2`)

### C. Courier Screens — 44 Frame `390×844` (9 Halaman Kategori)
18. `Courier Authentication` (`3:18`): **1 frame** — `driver-account-info` (`234:2`)
19. `Courier Dashboard` (`3:19`): **1 frame** — `driver-home` (`301:2`)
20. `Courier Order Management` (`3:20`): **4 frame** — `driver-shipment` (`302:2`) .. `driver-start-pickup` (`305:2`)
21. `Courier Delivery` (`3:21`): **10 frame** — `driver-delivery-flow` (`306:2`) .. `driver-delivery-summary` (`315:2`)
22. `Courier Income` (`3:22`): **10 frame** — `courier-dompet` (`250:2`) .. `courier-auto-payout-status` (`259:2`)
23. `Courier Withdrawal` (`3:23`): **10 frame** — `driver-withdraw` (`260:2`) .. `courier-kelola-dana` (`269:2`)
24. `Courier Profile` (`3:24`): **2 frame** — `driver-profile` (`270:2`), `driver-reviews` (`271:2`)
25. `Courier Settings` (`3:25`): **2 frame** — `driver-settings` (`316:2`), `driver-help` (`317:2`)
26. `Courier Other Screens` (`3:26`): **4 frame** — `driver-navigation-pickup` (`318:2`), `driver-navigation-delivery` (`319:2`), `courier-navigation` (`320:2`), `driver-earnings` (`321:2`)

### D. Flow & Interactive Prototype (2 Halaman)
27. `User Flow` (`3:27`): Peta alur Customer & Courier
28. `Interactive Prototype` (`3:28`):
    - **`Customer App Flow`** (`330:2` `C01_Landing`): **32 frame layar** + **4 overlay** (`OV_VehicleBottomSheet`, `OV_PinDialog`, `OV_ConfirmCancelDialog`, `OV_ConfirmLogoutDialog`).
    - **`Courier App Flow`** (`331:8` `K01_DriverHome`): **19 frame layar** + **1 overlay** (`OV_IncomingOrderSheet`).

---

## 3. Kendala Teknis Figma MCP & Solusi Diterapkan

1. **Tile Peta OpenStreetMap pada `html_to_figma` (`translate3d`)**: Tile OSM 256×256 di dalam `.leaflet-tile-pane` memakai `transform: translate3d(...)` sehingga sempat tersembunyi di Figma. **Solusi**: meratakan koordinat setiap tile terhadap `.leaflet-container` menjadi posisi 2D datar (`left`/`top` dalam px) serta memaksa `mix-blend-mode: normal` & `opacity: 1` sebelum ekspor HTML, terverifikasi melalui `get_screenshot` pada `tracking-detail`, `driver-detail-shipment`, dan `driver-navigation`.
2. **Ikon `fa-brands fa-whatsapp` (FontAwesome Pseudo-Element)**: Kelas FontAwesome tidak dirender saat konversi `html_to_figma`. **Solusi**: mengonversi setiap `.fa-whatsapp` menjadi `<svg>` vektor inline berwarna tepat sebelum ekspor sehingga ikon WhatsApp muncul tajam pada `home`, `tracking-detail`, `driver-detail-shipment`, dll.
3. **Background Berlapis `.dh-hero` (`driver-home`)**: Properti CSS `background-image: url('../../assets/images/bg2.png'), linear-gradient(...)` sempat hilang karena URL relatif CSS. **Solusi**: memecah layer latar menjadi gradien `#FF832B -> #FF5A00` + `<img>` skyline ter-embed Base64, terverifikasi via `get_screenshot` `301:2`.
4. **Normalisasi Ikon Material & Font Embed**: Meng-embed `Roboto` (subset latin), `Plus Jakarta Sans`, dan `Material Icons` sebagai `@font-face` Base64 serta menormalisasi `.material-icons-outlined` ke `.material-icons-round` agar seluruh ikon dan teks terkonversi presisi.
5. **Validasi API `setReactionsAsync` (`actions` Array)**: Figma Plugin API menolak field tunggal `action` maupun navigasi diri sendiri pada kontainer tab bar. **Solusi**: menggunakan `actions: [...]` serta membatasi pencarian tombol tab BottomNav berdasarkan lebar tab individu (`< 150px`), menghasilkan **135 reaksi aktif** dengan **0 broken destination**.

---

## 4. Elemen dengan Batasan Workflow Konversi HTML→Figma

- **Grafik `<canvas>` (`courier-charts.js`)**: Grafik di dalam `courier-riwayat-transaksi` dirender ke `<img src="data:image/png;base64,...">` saat serialisasi agar akurat secara piksel, sementara seluruh label teks dan bar chart HTML (`courier-earnings-overview`) tetap editable sepenuhnya.
- **Tile Peta Raster OSM (`256×256`)**: Ubin latar peta OpenStreetMap merupakan layer gambar raster; marker pin, label rute, garis polyline rute, kontrol peta, dan bottom sheet tetap menjadi node vektor/teks/frame Figma yang dapat diedit.
- **Frame Kategori vs *Master Component Instances***: Frame layar hasil `html_to_figma` pada `3:8`–`3:26` berbentuk Auto Layout / Frame / Text / Vector lokal agar akurat 1:1 terhadap HTML, sedangkan variasi komponen master reusable beserta token tersedia terpisah pada `Components Library` (`3:7`).
