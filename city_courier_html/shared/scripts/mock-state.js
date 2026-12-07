/* City Courier — Local Mock State & Demo Store (NON-BACKEND SIMULATION) */
(function (global) {
  'use strict';

  var STORAGE_KEY = 'city_courier_html_demo_state_v1';

  var DEFAULT_STATE = {
    isLoggedIn: true,
    isCourierVerified: true,
    courierStatus: 'on_delivery', // 'online' | 'offline' | 'on_delivery'
    biometricLocked: false,
    walletFrozen: false,
    hideBalance: false,
    danaConnected: true,
    danaPhone: '08******1234',
    hasPin: true,
    biometricEnabled: false,
    securityAlertsEnabled: true,
    user: {
      id: 1,
      name: 'Princenton Andrew B Masrikat',
      email: 'andrew.masrikat@gmail.com',
      phone: '085234567881',
      phone_verified: true,
      address: 'Real Estate Wisma Waru Indah, Wedoro, Waru, Sidoarjo',
      address_notes: 'Rumah cat putih dekat pos satpam',
      photo_url: ''
    },
    courier: {
      id: 'CR-8',
      name: 'Princenton Andrew B Masrikat',
      nik: '3515182509020001',
      phone: '085234567881',
      email: 'andrew.masrikat@gmail.com',
      city: 'Sidoarjo',
      address: 'Real Estate Wisma Waru Indah, Wedoro, Waru, Sidoarjo',
      vehicle_type: 'motor',
      vehicle_brand: 'Honda Vario 160',
      vehicle_color: 'Hitam Matte',
      vehicle_year: '2024',
      vehicle_plate: 'W 4920 SDC',
      is_verified: true,
      is_active: true,
      rating_avg: 4.9,
      rating_count: 42,
      walletAvailable: 1240000,
      walletPending: 215000
    },
    customerWallet: {
      available: 18400,
      pending: 0,
      reserved: 0,
      totalCredited: 70000,
      mode: 'sandbox'
    },
    wallet: {
      availableBalance: 485000,
      balance: 485000,
      pendingBalance: 0,
      totalCredited: 700000,
      isFrozen: false
    },
    walletTransactions: [
      { id: 'TX-001', type: 'topup', title: 'Top-Up via QRIS', subtitle: 'QRIS Instan', amount: 250000, isCredit: true, status: 'Berhasil', statusLabel: 'Berhasil', date: '09 Apr 2026, 11:20' },
      { id: 'TX-002', type: 'payment', title: 'Pembayaran Ongkir #CC261204A324', subtitle: 'Pickup City Courier', amount: 15800, isCredit: false, status: 'Berhasil', statusLabel: 'Berhasil', date: '09 Apr 2026, 09:45' },
      { id: 'TX-003', type: 'refund', title: 'Refund Pembatalan #CC2604011990', subtitle: 'Pengembalian Dana', amount: 16500, isCredit: true, status: 'Selesai', statusLabel: 'Berhasil', date: '05 Apr 2026, 16:10' },
      { id: 'TX-004', type: 'withdrawal', title: 'Tarik Dana ke BCA ••890', subtitle: 'Bank Transfer', amount: 150000, isCredit: false, status: 'Berhasil', statusLabel: 'Berhasil', date: '02 Apr 2026, 14:40' }
    ],
    courierWallet: {
      available: 1240000,
      pending: 215000,
      reserved: 0,
      today: 118500,
      week: 492000,
      month: 2840000
    },
    activeOrder: {
      is_active: true,
      awaiting_payment: false,
      has_courier: true,
      order_id: 'CC261204A324',
      resi: 'CC261204A324',
      status: 'Sedang Dikirim',
      status_raw: 'picking_up',
      estimated_time: '~25 mnt',
      courier_name: 'Princenton Andrew B Masrikat',
      courier_vehicle: 'Sepeda Motor • Honda Vario 160',
      courier_phone: '085234567881',
      sender_name: 'Andrew',
      sender_phone: '085234567881',
      sender_address: 'Real Estate Wisma Waru Indah, Wedoro, Waru, Sidoarjo',
      recipient_name: 'Fajar',
      recipient_phone: '081234567890',
      destination: 'Jl. Semolowaru No. 45, Menur Pumpungan, Sukolilo, Surabaya',
      status_message: 'Kurir sedang menuju lokasi penerima di Sukolilo, Surabaya',
      step: 1,
      is_delivered: false,
      item_type: 'Peralatan Rumah Tangga',
      weight: 1.5,
      price: 15800,
      payment_method: 'TUNAI'
    },
    addresses: [
      {
        id: 1,
        title: 'Rumah',
        contact_name: 'Andrew',
        phone: '085234567881',
        address: 'Real Estate Wisma Waru Indah, Wedoro, Waru, Sidoarjo',
        notes: 'Dekat Gerbang Utama',
        provinsi_id: '11',
        provinsi_name: 'Jawa Timur',
        kabupaten_id: '409',
        kabupaten_name: 'Sidoarjo',
        kecamatan_id: '5775',
        kecamatan_name: 'Waru',
        zip_code: '61256',
        is_default: true,
        is_favorite: true
      },
      {
        id: 2,
        title: 'Kantor / Kampus',
        contact_name: 'Fajar',
        phone: '081234567890',
        address: 'Gerbang Masuk Utama, Jl. Semolowaru No. 45, Menur Pumpungan, Sukolilo, Surabaya',
        notes: 'Titip di Pos Satpam',
        provinsi_id: '11',
        provinsi_name: 'Jawa Timur',
        kabupaten_id: '444',
        kabupaten_name: 'Surabaya',
        kecamatan_id: '6208',
        kecamatan_name: 'Sukolilo',
        zip_code: '60118',
        is_default: false,
        is_favorite: true
      }
    ],
    savedAddresses: [
      {
        id: 1,
        label: 'Rumah',
        name: 'Andrew Kusuma',
        phone: '081234567890',
        address: 'Jl. Dharmawangsa No. 45',
        subdistrict: 'Airlangga',
        district: 'Gubeng',
        city: 'Kota Surabaya',
        province: 'Jawa Timur',
        postalCode: '60286',
        is_primary: true,
        is_favorite: true
      },
      {
        id: 2,
        label: 'Kantor / Kampus',
        name: 'Rina Wijaya',
        phone: '081987654321',
        address: 'Jl. Raya Darmo No. 120',
        subdistrict: 'Darmo',
        district: 'Wonokromo',
        city: 'Kota Surabaya',
        province: 'Jawa Timur',
        postalCode: '60241',
        is_primary: false,
        is_favorite: true
      }
    ],
    pickupDraft: {
      sender: {
        id: 'addr_1',
        name: 'Andrew Pratama',
        phone: '081234567890',
        address: 'Jl. Ahmad Yani No. 142',
        district: 'Wonokromo',
        city: 'Surabaya'
      },
      receiver: {
        id: 'addr_2',
        name: 'Siti Nurhaliza',
        phone: '085612345678',
        address: 'Jl. Raya Darmo Permai Selatan No. 88',
        district: 'Dukuh Pakis',
        city: 'Surabaya'
      },
      isScheduled: false,
      scheduleDay: 'today',
      scheduleSlot: 'slot_2',
      scheduledDateLabel: 'Hari Ini',
      scheduledTimeText: '10:00 AM',
      scheduleTimeText: '10:00 AM',
      itemSaved: true,
      jenisKiriman: 'Barang',
      kategori: 'lainnya',
      itemKategori: 'elektronik',
      deskripsi: 'Peralatan Rumah Tangga',
      itemDeskripsi: 'Elektronik & Aksesoris',
      weightKg: 2.0,
      itemBerat: 2.0,
      qty: 1,
      itemJumlah: 1,
      length: 30,
      itemPanjang: 30,
      width: 20,
      itemLebar: 20,
      height: 15,
      itemTinggi: 15,
      vehicleId: 'motor',
      vehicle: 'motor',
      asuransi: false,
      packingKayu: false,
      notes: '',
      distanceKm: 6.2,
      totalCost: 15800
    },
    dropoffDraft: {
      sender: null,
      receiver: null,
      dropPoint: {
        id: 1,
        name: 'Drop Point City Courier Waru',
        address: 'Jl. Brigjend Katamso No. 12, Wedoro, Waru, Sidoarjo',
        schedule: '08:00 - 21:00',
        rating: 4.9,
        distance: '0.8 km'
      },
      itemSaved: true,
      itemName: 'Dokumen Kontrak & Elektronik',
      itemWeightKg: 2.0,
      itemQty: 1,
      asuransi: false,
      packingKayu: false,
      service: {
        code: 'REG',
        courier_name: 'City Courier',
        courierName: 'City Courier Dropoff',
        service: 'Reguler',
        serviceName: 'Reguler Express',
        display_title: 'City Courier - Reguler',
        price: 12000,
        duration: '1 - 2 Hari',
        etd: 'Estimasi 1-2 hari'
      },
      asuransi: false,
      packingKayu: false
    },
    daftarKurir: {
      phone: '85234567881',
      area: 'Sidoarjo',
      vehicleType: 'motor',
      name: 'Budi Santoso',
      nik: '3273011508901234',
      birthPlace: 'Surabaya',
      birthDate: '25/09/2002',
      gender: 'Laki-laki',
      email: 'budi.santoso@gmail.com',
      address: 'Jl. Semolowaru No. 12, Surabaya',
      city: 'Surabaya',
      vehicleBrand: 'Honda Vario 160',
      vehicleYear: '2023',
      vehiclePlate: 'L 4521 AB',
      plateNumber: 'L 4521 AB',
      ktpUploaded: false,
      simUploaded: false,
      stnkUploaded: false,
      skckUploaded: false,
      facePhotoCaptured: false,
      submitted: false
    },
    savedLocations: [],
    trackingHistory: [
      { resi: 'CC26120427D2', status: 'confirmed' },
      { resi: 'CC261204A324', status: 'picking_up' }
    ]
  };

  function deepClone(obj) {
    return JSON.parse(JSON.stringify(obj));
  }

  function load() {
    try {
      var raw = global.localStorage.getItem(STORAGE_KEY);
      var merged = raw ? Object.assign(deepClone(DEFAULT_STATE), JSON.parse(raw)) : deepClone(DEFAULT_STATE);
      if (merged.courier && merged.courierWallet) {
        if (merged.courier.walletAvailable === undefined) merged.courier.walletAvailable = merged.courierWallet.available;
        if (merged.courier.walletPending === undefined) merged.courier.walletPending = merged.courierWallet.pending;
      }
      if (merged.daftarKurir) {
        merged.daftarKurir.plateNumber = merged.daftarKurir.plateNumber || merged.daftarKurir.vehiclePlate || 'L 4521 AB';
      }
      return merged;
    } catch (e) {
      return deepClone(DEFAULT_STATE);
    }
  }

  function save(state) {
    try {
      global.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (e) {
      // ignore storage quota errors on file://
    }
  }

  function update(mutator) {
    var st = load();
    mutator(st);
    save(st);
    return st;
  }

  function reset() {
    var fresh = deepClone(DEFAULT_STATE);
    save(fresh);
    return fresh;
  }

  function getQueryParam(name) {
    try {
      var params = new URLSearchParams(global.location.search);
      return params.get(name);
    } catch (e) {
      return null;
    }
  }

  global.CCState = {
    DEFAULT_STATE: DEFAULT_STATE,
    load: load,
    save: save,
    update: update,
    reset: reset,
    getQueryParam: getQueryParam
  };
})(window);
