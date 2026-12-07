/* City Courier — Shared Formatters, Vehicle Config & Tariff Calculator */
(function (global) {
  'use strict';

  function formatRupiah(value, options) {
    var opts = options || {};
    var withPrefix = opts.withPrefix !== false;
    var num = Math.round(Number(value) || 0);
    var neg = num < 0;
    var abs = Math.abs(num);
    var formatted = String(abs).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
    var prefix = withPrefix ? 'Rp ' : '';
    return (neg ? '-' : '') + prefix + formatted;
  }

  function formatRupiahCompact(value) {
    var num = Math.round(Number(value) || 0);
    var abs = Math.abs(num);
    var formatted = String(abs).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
    return (num < 0 ? '-' : '') + 'Rp' + formatted;
  }

  function formatRupiahDigits(value) {
    return formatRupiah(value, { withPrefix: false });
  }

  function maskPhone(phone) {
    var s = String(phone || '').trim();
    if (s.length < 7) return s;
    return s.slice(0, 4) + '••••••••' + s.slice(s.length - 2);
  }

  function compactLocation(raw) {
    if (!raw) return '-';
    var parts = String(raw).split(',').map(function (p) { return p.trim(); }).filter(Boolean);
    if (parts.length <= 2) return parts.join(', ');
    return parts[0] + ', ' + parts[parts.length - 1];
  }

  var VEHICLES = [
    {
      id: 'motor',
      name: 'Motor',
      maxWeight: 20,
      maxLength: 40,
      maxWidth: 40,
      maxHeight: 50,
      tagBadge: 'CEPAT',
      shortDescription: 'Langsung dijemput & dikirim',
      icon: 'two_wheeler',
      baseFare: 9000,
      perKm: 1800,
      weightFreeKg: 5,
      perKgOver: 800,
      prepMins: 15,
      minsPerKm: 2.5
    },
    {
      id: 'mobil',
      name: 'Mobil',
      maxWeight: 100,
      maxLength: 100,
      maxWidth: 100,
      maxHeight: 80,
      tagBadge: 'MUATAN BESAR',
      shortDescription: 'Cocok untuk barang besar & banyak',
      icon: 'directions_car',
      baseFare: 16000,
      perKm: 3000,
      weightFreeKg: 20,
      perKgOver: 500,
      prepMins: 20,
      minsPerKm: 3.5
    },
    {
      id: 'pickup_truck',
      name: 'Pickup Truck',
      maxWeight: 800,
      maxLength: 220,
      maxWidth: 150,
      maxHeight: 120,
      tagBadge: 'BAK TERBUKA',
      shortDescription: 'Barang besar & muatan bak pickup',
      icon: 'airport_shuttle',
      baseFare: 65000,
      perKm: 6500,
      weightFreeKg: 100,
      perKgOver: 400,
      prepMins: 25,
      minsPerKm: 4.0
    },
    {
      id: 'box_truck',
      name: 'Box Truck',
      maxWeight: 2000,
      maxLength: 310,
      maxWidth: 170,
      maxHeight: 170,
      tagBadge: 'BOX TERTUTUP',
      shortDescription: 'Kargo tertutup aman dari hujan',
      icon: 'local_shipping',
      baseFare: 95000,
      perKm: 8500,
      weightFreeKg: 300,
      perKgOver: 350,
      prepMins: 30,
      minsPerKm: 4.5
    },
    {
      id: 'large_truck',
      name: 'Large Truck',
      maxWeight: 5000,
      maxLength: 420,
      maxWidth: 200,
      maxHeight: 200,
      tagBadge: 'KARGO BERAT',
      shortDescription: 'Muatan ekstra besar & industri',
      icon: 'fire_truck',
      baseFare: 165000,
      perKm: 12500,
      weightFreeKg: 1000,
      perKgOver: 300,
      prepMins: 40,
      minsPerKm: 5.0
    }
  ];

  var GRID_VEHICLE_ORDER = ['motor', 'mobil', 'box_truck', 'pickup_truck', 'large_truck'];

  function getVehicleById(id) {
    var norm = String(id || 'motor').toLowerCase().trim();
    for (var i = 0; i < VEHICLES.length; i++) {
      if (VEHICLES[i].id === norm) return VEHICLES[i];
    }
    return VEHICLES[0];
  }

  function calculateVolumetricWeight(l, w, h) {
    var p = Number(l) || 0;
    var lb = Number(w) || 0;
    var t = Number(h) || 0;
    if (p <= 0 || lb <= 0 || t <= 0) return 0;
    return (p * lb * t) / 6000;
  }

  function calculateShippingWeight(actualKg, l, w, h) {
    var actual = Number(actualKg) || 0;
    var vol = calculateVolumetricWeight(l, w, h);
    return Math.max(actual, vol);
  }

  function vehicleFits(v, weightKg, l, w, h) {
    var reasons = [];
    if (weightKg > v.maxWeight) {
      reasons.push('Berat ' + weightKg.toFixed(1) + ' kg melebihi batas ' + v.name + ' (' + v.maxWeight + ' kg)');
    }
    if (l > v.maxLength) reasons.push('Panjang ' + l + ' cm melebihi batas (' + v.maxLength + ' cm)');
    if (w > v.maxWidth) reasons.push('Lebar ' + w + ' cm melebihi batas (' + v.maxWidth + ' cm)');
    if (h > v.maxHeight) reasons.push('Tinggi ' + h + ' cm melebihi batas (' + v.maxHeight + ' cm)');
    return { fits: reasons.length === 0, reasons: reasons };
  }

  function detectVehicle(weightKg, l, w, h) {
    var shippingWeight = calculateShippingWeight(weightKg, l, w, h);
    var vol = calculateVolumetricWeight(l, w, h);
    for (var i = 0; i < VEHICLES.length; i++) {
      var check = vehicleFits(VEHICLES[i], shippingWeight, l || 0, w || 0, h || 0);
      if (check.fits) {
        return {
          isOverCapacity: false,
          recommended: VEHICLES[i],
          shippingWeight: shippingWeight,
          volumetricWeight: vol,
          actualWeight: Number(weightKg) || 0,
          message: VEHICLES[i].name + ' direkomendasikan untuk muatan ini.',
          exceededReasons: []
        };
      }
    }
    var lastCheck = vehicleFits(VEHICLES[VEHICLES.length - 1], shippingWeight, l || 0, w || 0, h || 0);
    return {
      isOverCapacity: true,
      recommended: null,
      shippingWeight: shippingWeight,
      volumetricWeight: vol,
      actualWeight: Number(weightKg) || 0,
      message: 'Muatan melebihi kapasitas maksimal seluruh armada standar (Maks. 5.000 kg / 420×200×200 cm).',
      exceededReasons: lastCheck.reasons
    };
  }

  function calculateVehiclePrice(vehicleId, distanceKm, shippingWeightKg) {
    var v = getVehicleById(vehicleId);
    var dist = Math.max(1, Number(distanceKm) || 5);
    var wt = Math.max(0.5, Number(shippingWeightKg) || 1);
    var distCost = dist > 3 ? (dist - 3) * v.perKm : 0;
    var weightCost = wt > v.weightFreeKg ? (wt - v.weightFreeKg) * v.perKgOver : 0;
    var raw = v.baseFare + distCost + weightCost;
    return Math.round(raw / 100) * 100;
  }

  function calculateDurationText(vehicleId, distanceKm) {
    var v = getVehicleById(vehicleId);
    var dist = Math.max(1, Number(distanceKm) || 5);
    var mins = Math.round(v.prepMins + dist * v.minsPerKm);
    var maxMins = mins + 10;
    return mins + ' - ' + maxMins + ' mnt';
  }

  var PICKUP_SLOTS = [
    { id: 'slot_1', title: '08:00 AM – 10:00 AM', timeOnly: '08:00 AM' },
    { id: 'slot_2', title: '10:00 AM – 12:00 PM', timeOnly: '10:00 AM' },
    { id: 'slot_3', title: '01:00 PM – 03:00 PM', timeOnly: '01:00 PM' },
    { id: 'slot_4', title: '03:00 PM – 05:00 PM', timeOnly: '03:00 PM' },
    { id: 'slot_5', title: '05:00 PM – 07:00 PM', timeOnly: '05:00 PM' }
  ];

  global.CCFormat = {
    formatRupiah: formatRupiah,
    formatRupiahCompact: formatRupiahCompact,
    formatRupiahDigits: formatRupiahDigits,
    maskPhone: maskPhone,
    compactLocation: compactLocation,
    VEHICLES: VEHICLES,
    GRID_VEHICLE_ORDER: GRID_VEHICLE_ORDER,
    PICKUP_SLOTS: PICKUP_SLOTS,
    getVehicleById: getVehicleById,
    calculateVolumetricWeight: calculateVolumetricWeight,
    calculateShippingWeight: calculateShippingWeight,
    vehicleFits: vehicleFits,
    detectVehicle: detectVehicle,
    calculateVehiclePrice: calculateVehiclePrice,
    calculateDurationText: calculateDurationText
  };
})(window);
