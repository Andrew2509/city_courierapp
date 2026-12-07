/* City Courier — Courier Docked BottomNavigation & PickupRequestNotification */
(function (global) {
  'use strict';

  function renderDriverNav(activeIndex) {
    var items = [
      { idx: 0, label: 'Beranda', out: 'home', solid: 'home', href: 'driver-home.html' },
      { idx: 1, label: 'Shipment', out: 'local_shipping', solid: 'local_shipping', href: 'driver-shipment.html' },
      { idx: 2, label: 'Pendapatan', out: 'account_balance_wallet', solid: 'account_balance_wallet', href: 'courier-dompet.html' },
      { idx: 3, label: 'Profile', out: 'person_outline', solid: 'person', href: 'driver-profile.html' }
    ];
    return (
      '<nav class="cc-driver-bottom-nav" aria-label="Navigasi Courier">' +
        items.map(function (it) {
          var active = it.idx === activeIndex;
          return '<button type="button" class="cc-driver-nav-item' + (active ? ' active' : '') + '" data-dnav="' + it.idx + '" data-href="' + it.href + '">' +
            '<span class="' + (active ? 'material-icons' : 'material-icons-outlined') + '">' + (active ? it.solid : it.out) + '</span>' +
            '<span class="cc-driver-nav-label">' + it.label + '</span>' +
          '</button>';
        }).join('') +
      '</nav>'
    );
  }

  function bindDriverNav(root, activeIndex) {
    (root || document).querySelectorAll('[data-dnav]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var idx = Number(btn.getAttribute('data-dnav'));
        if (idx === activeIndex) return;
        global.CCNav.go(btn.getAttribute('data-href'));
      });
    });
  }

  /* PickupRequestNotification modal (pickup_request_notification.dart) */
  function showIncomingRequestSheet(req) {
    var r = req || {
      customerName: 'Siti Aminah',
      address: 'Jl. Ngagel Jaya Selatan No. 48, Gubeng, Surabaya',
      distanceKm: '2.4',
      estimatedMinutes: '10'
    };
    var wrap = document.createElement('div');
    wrap.innerHTML =
      '<div style="font-size:20px;font-weight:800;color:#1E293B;margin-bottom:4px;">Permintaan Jemput Baru</div>' +
      '<div style="font-size:14px;color:#64748B;margin-bottom:14px;">Dari Pelanggan: ' + r.customerName + '</div>' +
      '<div style="height:140px;border-radius:12px;background:#E2E8F0;display:flex;flex-direction:column;align-items:center;justify-content:center;color:#64748B;margin-bottom:14px;">' +
        '<span class="material-icons-round" style="font-size:40px;">map</span>' +
        '<span style="font-size:11px;margin-top:4px;">Pratinjau Lokasi Jemput</span>' +
      '</div>' +
      '<div style="font-size:13px;font-weight:700;color:#0F172A;">Lokasi Jemput:</div>' +
      '<div style="font-size:13.5px;color:#334155;margin-top:2px;">' + r.address + '</div>' +
      '<div style="font-size:12.5px;color:#64748B;margin-top:4px;margin-bottom:18px;">' + r.distanceKm + ' km • ' + r.estimatedMinutes + ' menit</div>' +
      '<div style="display:grid;grid-template-columns:1fr 1fr;gap:12px;">' +
        '<button type="button" data-req-reject class="cc-btn" style="background:#EF4444;color:#FFF;min-height:46px;border-radius:12px;">Tolak</button>' +
        '<button type="button" data-req-accept class="cc-btn" style="background:#2196F3;color:#FFF;min-height:46px;border-radius:12px;">Terima</button>' +
      '</div>';

    var s = global.CCSheet.open({ content: wrap, dismissible: false, hideHandle: true, floating: true });
    wrap.querySelector('[data-req-reject]').addEventListener('click', function () {
      s.close();
      global.CCToast.show('[Demo UI] Penawaran order ditolak.', 'dark');
    });
    wrap.querySelector('[data-req-accept]').addEventListener('click', function () {
      s.close();
      global.CCToast.show('[Demo UI] Pesanan diterima! Mengarahkan ke detail pengiriman.', 'success');
      setTimeout(function () { global.CCNav.go('driver-detail-shipment.html'); }, 500);
    });
  }

  global.CCDriverNav = {
    render: renderDriverNav,
    bind: bindDriverNav,
    showIncomingRequest: showIncomingRequestSheet
  };
})(window);
