/* City Courier — Shared DriverNavigationScreen Renderer (driver_navigation_screen.dart) */
(function (global) {
  'use strict';

  function mountDriverNavigation(opts) {
    var o = opts || {};
    var root = document.getElementById('appRoot');
    var CCState = global.CCState;
    var CCNav = global.CCNav;
    var CCMaps = global.CCMaps;
    var CCTraffic = global.CCTraffic;
    var CCToast = global.CCToast;
    var CCDialog = global.CCDialog;
    var CCShell = global.CCShell;

    var phase = CCState.getQueryParam('phase') || o.defaultPhase || 'delivery';
    var viewState = CCState.getQueryParam('state') || 'navigating';
    var is3D = true;
    var muted = false;
    var sheetExpanded = false;
    var zoom = 16;

    function render() {
      var isPickup = phase === 'pickup';
      var isArrived = viewState === 'arrived';
      var isOffRoute = viewState === 'offroute';
      var destName = isPickup ? 'Andrew Kusuma' : 'Rina Wijaya';
      var destAddr = isPickup ? 'Jl. Dharmawangsa No. 45, Gubeng, Surabaya' : 'Jl. Raya Darmo No. 120, Wonokromo, Surabaya';
      var phaseLabel = isPickup ? 'Menuju Pengirim' : 'Menuju Penerima';
      var sheetClearance = isArrived ? 295 : (sheetExpanded ? 236 : 114);

      root.innerHTML =
        '<div style="position:relative;flex:1;overflow:hidden;background:#0F172A;display:flex;flex-direction:column;">' +
          '<div id="navMapCanvas" style="position:absolute;inset:0;z-index:1;"></div>' +

          '<div style="position:relative;z-index:10;padding:34px 16px 0;display:flex;flex-direction:column;align-items:flex-start;">' +
            '<div style="width:100%;background:#0A6051;color:#FFFFFF;padding:14px 16px;border-radius:18px 18px 18px 0;box-shadow:0 4px 10px rgba(0,0,0,0.26);display:flex;align-items:center;gap:14px;">' +
              '<div style="display:flex;flex-direction:column;align-items:center;flex-shrink:0;">' +
                '<span class="material-icons-round" style="font-size:30px;">' + (isPickup ? 'turn_left' : 'turn_right') + '</span>' +
                '<span style="font-size:11.5px;font-weight:700;margin-top:2px;">250 m</span>' +
              '</div>' +
              '<div style="flex:1;min-width:0;">' +
                '<span style="color:rgba(255,255,255,0.92);font-size:13.5px;font-weight:500;">' + (isPickup ? 'Belok kiri ke ' : 'Belok kanan ke ') + '</span>' +
                '<span style="color:#FFFFFF;font-size:21px;font-weight:700;line-height:1.2;">' + (isPickup ? 'Jl. Dharmawangsa' : 'Jl. Raya Darmo') + '</span>' +
              '</div>' +
            '</div>' +
            '<div data-testid="nav_then_pill" style="background:#07493E;color:#FFFFFF;padding:7px 14px;border-radius:0 0 14px 14px;box-shadow:0 3px 8px rgba(0,0,0,0.26);display:inline-flex;align-items:center;gap:8px;">' +
              '<span style="font-size:13.5px;font-weight:600;">Kemudian</span>' +
              '<span class="material-icons-round" style="font-size:19px;">straight</span>' +
            '</div>' +

            (isOffRoute
              ? '<div style="width:100%;margin-top:8px;background:#FEF3C7;border:1px solid #F59E0B;border-radius:12px;padding:9px 12px;color:#92400E;font-size:12px;font-weight:700;display:flex;align-items:center;gap:8px;box-shadow:0 3px 8px rgba(0,0,0,0.12);">' +
                  '<span class="material-icons-round" style="font-size:18px;color:#D97706;">alt_route</span>' +
                  '<span>Di luar rute — menghitung ulang jalur tercepat...</span>' +
                '</div>'
              : '') +

            '<div style="width:100%;margin-top:8px;background:#FFFFFF;border:1px solid #FED7AA;border-radius:14px;padding:10px 12px;box-shadow:0 4px 12px rgba(0,0,0,0.10);display:flex;align-items:center;justify-content:space-between;gap:8px;">' +
              '<div style="display:flex;align-items:center;gap:8px;min-width:0;">' +
                '<span class="material-icons-round" style="font-size:18px;color:#EA580C;flex-shrink:0;">traffic</span>' +
                '<span style="font-size:11.5px;font-weight:700;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">Kepadatan +4 mnt di Jl. Diponegoro</span>' +
              '</div>' +
              '<button type="button" id="btnBannerAlt" style="border:none;background:#FFF7ED;color:#EC5B13;border-radius:8px;padding:5px 10px;font-size:11px;font-weight:800;cursor:pointer;flex-shrink:0;">Rute Alternatif</button>' +
            '</div>' +
          '</div>' +

          (!isArrived
            ? '<div style="position:absolute;left:16px;bottom:' + sheetClearance + 'px;z-index:10;display:flex;flex-direction:column;align-items:flex-start;gap:8px;">' +
                '<div style="background:#FFFFFF;border-radius:20px;border:1px solid #E2E8F0;padding:5px 10px;box-shadow:0 2px 8px rgba(0,0,0,0.08);display:inline-flex;align-items:center;gap:5px;">' +
                  '<span class="material-icons-round" style="font-size:15px;color:#FF5A00;">speed</span>' +
                  '<span style="font-size:13.5px;font-weight:900;color:#0F172A;">38</span>' +
                  '<span style="font-size:10.5px;font-weight:700;color:#64748B;">km/j</span>' +
                '</div>' +
                '<button type="button" id="btnRecenter" style="background:#FFFFFF;border-radius:24px;border:1.5px solid #FF5A00;padding:9px 14px;box-shadow:0 3px 10px rgba(0,0,0,0.10);display:inline-flex;align-items:center;gap:6px;cursor:pointer;">' +
                  '<span class="material-icons-outlined" style="font-size:17px;color:#FF5A00;">near_me</span>' +
                  '<span style="font-size:13px;font-weight:800;color:#FF5A00;">Tengahkan</span>' +
                '</button>' +
              '</div>' +
              '<div style="position:absolute;right:16px;bottom:' + sheetClearance + 'px;z-index:10;display:flex;flex-direction:column;align-items:center;gap:6px;">' +
                '<button type="button" id="btnCompass" aria-label="Kompas Utara" style="width:42px;height:42px;border-radius:50%;border:1px solid #E2E8F0;background:#FFFFFF;box-shadow:0 3px 10px rgba(0,0,0,0.09);display:flex;flex-direction:column;align-items:center;justify-content:center;cursor:pointer;">' +
                  '<span style="font-size:8px;font-weight:900;color:#DC2626;line-height:1;">U</span>' +
                  '<span class="material-icons-round" style="font-size:18px;color:#0F172A;line-height:1;">navigation</span>' +
                '</button>' +
                '<button type="button" id="btnTilt" style="width:42px;height:42px;border-radius:50%;border:' + (is3D ? '1.5px solid #0A6051' : '1px solid #E2E8F0') + ';background:#FFFFFF;box-shadow:0 3px 10px rgba(0,0,0,0.09);font-size:12.5px;font-weight:900;color:' + (is3D ? '#0A6051' : '#0F172A') + ';cursor:pointer;">' + (is3D ? '3D' : '2D') + '</button>' +
                '<button type="button" id="btnSound" aria-label="Suara Navigasi" style="width:40px;height:40px;border-radius:50%;border:1px solid #E2E8F0;background:#FFFFFF;box-shadow:0 3px 10px rgba(0,0,0,0.08);display:flex;align-items:center;justify-content:center;cursor:pointer;">' +
                  '<span class="material-icons-round" style="font-size:20px;color:#0F172A;">' + (muted ? 'volume_off' : 'volume_up') + '</span>' +
                '</button>' +
                '<div style="width:40px;background:#FFFFFF;border-radius:20px;border:1px solid #E2E8F0;box-shadow:0 3px 10px rgba(0,0,0,0.08);display:flex;flex-direction:column;align-items:center;overflow:hidden;">' +
                  '<button type="button" id="btnZoomIn" aria-label="Perbesar" style="width:40px;height:34px;border:none;background:transparent;display:flex;align-items:center;justify-content:center;cursor:pointer;"><span class="material-icons-round" style="font-size:19px;color:#0F172A;">add</span></button>' +
                  '<div style="width:24px;height:1px;background:#E2E8F0;"></div>' +
                  '<button type="button" id="btnZoomOut" aria-label="Perkecil" style="width:40px;height:34px;border:none;background:transparent;display:flex;align-items:center;justify-content:center;cursor:pointer;"><span class="material-icons-round" style="font-size:19px;color:#0F172A;">remove</span></button>' +
                '</div>' +
                '<button type="button" id="btnIncident" aria-label="Laporkan Insiden" style="margin-top:2px;width:40px;height:40px;border-radius:50%;border:1px solid #E2E8F0;background:#FFFFFF;box-shadow:0 3px 10px rgba(0,0,0,0.08);display:flex;align-items:center;justify-content:center;cursor:pointer;">' +
                  '<span class="material-icons-round" style="font-size:20px;color:#FF5A00;">warning_amber</span>' +
                '</button>' +
              '</div>'
            : '') +

          '<div style="position:relative;z-index:12;margin-top:auto;background:#FFFFFF;border-radius:24px 24px 0 0;padding:8px 18px 16px;box-shadow:0 -6px 20px rgba(0,0,0,0.12);">' +
            '<div id="btnToggleSheet" style="width:36px;height:4px;border-radius:2px;background:#E2E8F0;margin:2px auto 10px;cursor:pointer;"></div>' +

            (isArrived
              ? '<div style="text-align:center;">' +
                  '<div style="width:56px;height:56px;border-radius:50%;background:#E8F7EE;color:#1A9E8C;display:flex;align-items:center;justify-content:center;margin:0 auto 12px;">' +
                    '<span class="material-icons-round" style="font-size:34px;">check_circle</span>' +
                  '</div>' +
                  '<div style="font-size:16px;font-weight:800;color:#0F172A;">Anda telah tiba</div>' +
                  '<div style="font-size:12.5px;color:#64748B;margin-top:4px;">' + (isPickup ? 'Anda telah tiba di lokasi pengirim.' : 'Anda telah tiba di lokasi penerima.') + '</div>' +
                  '<div style="font-size:11.5px;font-weight:600;color:#1A9E8C;margin-top:4px;">Mengalihkan otomatis ke halaman berikutnya...</div>' +
                  '<div style="display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-top:16px;">' +
                    '<button type="button" id="btnArrWa" style="padding:14px 8px;border-radius:14px;border:1px solid rgba(22,163,74,0.55);background:#ECFDF5;color:#16A34A;font-size:12.5px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:6px;cursor:pointer;">' +
                      '<i class="fa-brands fa-whatsapp" style="font-size:18px;"></i><span>' + (isPickup ? 'WA Pengirim' : 'WA Penerima') + '</span>' +
                    '</button>' +
                    '<button type="button" id="btnArrivedNext" style="padding:14px 8px;border-radius:14px;border:none;background:#FF5A00;color:#FFFFFF;font-size:13px;font-weight:700;cursor:pointer;">' + (isPickup ? 'Konfirmasi Tiba di Pengirim' : 'Konfirmasi Tiba di Penerima') + '</button>' +
                  '</div>' +
                  '<button type="button" id="btnCloseNavArrived" style="margin-top:8px;background:none;border:none;color:#64748B;font-size:13px;font-weight:600;cursor:pointer;">Tutup Navigasi</button>' +
                '</div>'
              : '<div>' +
                  '<div style="display:flex;align-items:center;justify-content:space-between;gap:10px;">' +
                    '<button type="button" id="btnEndNav" aria-label="Akhiri Navigasi" style="width:46px;height:46px;border-radius:50%;border:1.5px solid #CBD5E1;background:#FFFFFF;color:#0F172A;display:flex;align-items:center;justify-content:center;cursor:pointer;flex-shrink:0;">' +
                      '<span class="material-icons-round" style="font-size:24px;">close</span>' +
                    '</button>' +
                    '<div id="btnEtaToggle" style="flex:1;text-align:center;cursor:pointer;">' +
                      '<div style="display:inline-flex;align-items:center;gap:6px;">' +
                        '<span style="font-size:22px;font-weight:800;color:#0F7B4A;line-height:1.1;">9 mnt</span>' +
                        '<span class="material-icons-round" style="font-size:16px;color:#16A34A;">eco</span>' +
                      '</div>' +
                      '<div style="display:flex;align-items:center;justify-content:center;gap:2px;margin-top:2px;">' +
                        '<span style="font-size:13.5px;font-weight:600;color:#64748B;">3.4 km • 14:32</span>' +
                        '<span class="material-icons-round" style="font-size:16px;color:#94A3B8;">' + (sheetExpanded ? 'keyboard_arrow_down' : 'keyboard_arrow_up') + '</span>' +
                      '</div>' +
                    '</div>' +
                    '<button type="button" id="btnAltRoute" aria-label="Rute Alternatif" style="position:relative;width:46px;height:46px;border-radius:50%;border:1.5px solid #CBD5E1;background:#FFFFFF;color:#0F172A;display:flex;align-items:center;justify-content:center;cursor:pointer;flex-shrink:0;">' +
                      '<span class="material-icons-round" style="font-size:22px;">alt_route</span>' +
                      '<span style="position:absolute;top:1px;right:1px;width:11px;height:11px;border-radius:50%;background:#16A34A;border:2px solid #FFFFFF;"></span>' +
                    '</button>' +
                  '</div>' +
                  (sheetExpanded
                    ? '<div style="margin-top:12px;border-top:1px solid #F1F5F9;padding-top:12px;">' +
                        '<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:10px;">' +
                          '<div style="display:flex;align-items:center;gap:8px;">' +
                            '<span style="padding:4px 10px;border-radius:20px;background:' + (isPickup ? '#FFF7ED' : '#E8F7EE') + ';border:1.2px solid ' + (isPickup ? '#FF5A00' : '#0F7B4A') + ';color:' + (isPickup ? '#FF5A00' : '#0F7B4A') + ';font-size:10.5px;font-weight:800;">' + phaseLabel + '</span>' +
                            '<span style="font-size:11.5px;font-weight:800;color:#475569;">CC-20260409-0021</span>' +
                          '</div>' +
                          '<button type="button" id="btnSimArrived" style="border:none;background:#FFF7ED;color:#FF5A00;border-radius:8px;padding:4px 8px;font-size:10.5px;font-weight:800;cursor:pointer;">Sudah Tiba</button>' +
                        '</div>' +
                        '<div style="display:flex;align-items:center;gap:12px;">' +
                          '<div style="width:40px;height:40px;border-radius:12px;background:#FFF7ED;color:#FF5A00;display:flex;align-items:center;justify-content:center;flex-shrink:0;">' +
                            '<span class="material-icons-' + (isPickup ? 'outlined' : 'round') + '" style="font-size:20px;">' + (isPickup ? 'inventory_2' : 'location_on') + '</span>' +
                          '</div>' +
                          '<div style="flex:1;min-width:0;">' +
                            '<div style="font-size:10.5px;font-weight:600;color:#64748B;">' + (isPickup ? 'Titik Penjemputan:' : 'Titik Pengantaran:') + '</div>' +
                            '<div style="font-size:14px;font-weight:800;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + destName + '</div>' +
                            '<div style="font-size:11.5px;color:#64748B;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + destAddr + '</div>' +
                          '</div>' +
                          '<button type="button" id="btnWaNav" class="cc-wa-btn" style="width:40px;height:40px;" aria-label="Chat WA">' +
                            '<i class="fa-brands fa-whatsapp" style="font-size:19px;"></i>' +
                          '</button>' +
                        '</div>' +
                      '</div>'
                    : '') +
                '</div>') +
          '</div>' +
        '</div>';

      var map = CCMaps.createMap('navMapCanvas', {
        center: [-7.283, 112.744], zoom: zoom, traffic: true,
        route: [[-7.2756, 112.7521], [-7.283, 112.744], [-7.2912, 112.7376]],
        markers: [
          { lat: -7.283, lng: 112.744, type: 'courier', label: 'Kurir' },
          { lat: -7.2912, lng: 112.7376, type: 'dropoff', label: 'Tujuan' }
        ]
      });

      var bannerAlt = document.getElementById('btnBannerAlt');
      if (bannerAlt) bannerAlt.addEventListener('click', function () { CCTraffic.showRouteAlternativesSheet(); });

      if (!isArrived) {
        document.getElementById('btnTilt').addEventListener('click', function () { is3D = !is3D; CCToast.show('Kamera ' + (is3D ? '3D Tilt' : '2D Top-Down'), 'dark'); render(); });
        document.getElementById('btnSound').addEventListener('click', function () { muted = !muted; render(); });
        document.getElementById('btnCompass').addEventListener('click', function () { CCToast.show('Arah kompas direset ke Utara.', 'dark'); });
        document.getElementById('btnRecenter').addEventListener('click', function () { CCToast.show('Kamera ditengahkan ke posisi kurir.', 'dark'); });
        document.getElementById('btnZoomIn').addEventListener('click', function () { zoom = Math.min(18, zoom + 1); if (map && map.setZoom) map.setZoom(zoom); });
        document.getElementById('btnZoomOut').addEventListener('click', function () { zoom = Math.max(11, zoom - 1); if (map && map.setZoom) map.setZoom(zoom); });
        document.getElementById('btnIncident').addEventListener('click', function () { CCTraffic.showRoadIncidentReportSheet(); });

        document.getElementById('btnToggleSheet').addEventListener('click', function () { sheetExpanded = !sheetExpanded; render(); });
        document.getElementById('btnEtaToggle').addEventListener('click', function () { sheetExpanded = !sheetExpanded; render(); });
        document.getElementById('btnAltRoute').addEventListener('click', function () { CCTraffic.showRouteAlternativesSheet(); });
        document.getElementById('btnEndNav').addEventListener('click', function () {
          CCDialog.confirm({
            title: 'Akhiri navigasi?',
            message: 'Anda akan keluar dari panduan rute turn-by-turn.',
            cancelLabel: 'Batal',
            confirmLabel: 'Ya, Akhiri',
            danger: true,
            onConfirm: function () { CCNav.back('driver-delivery-flow.html'); }
          });
        });

        var simArr = document.getElementById('btnSimArrived');
        if (simArr) simArr.addEventListener('click', function () { viewState = 'arrived'; render(); });
        var waBtn = document.getElementById('btnWaNav');
        if (waBtn) waBtn.addEventListener('click', function () { CCNav.openWhatsApp('081234567890', isPickup ? 'Pengirim' : 'Penerima', 'CC-20260409-0021'); });
      } else {
        document.getElementById('btnArrWa').addEventListener('click', function () {
          CCNav.openWhatsApp('081234567890', isPickup ? 'Pengirim' : 'Penerima', 'CC-20260409-0021');
        });
        document.getElementById('btnArrivedNext').addEventListener('click', function () {
          CCNav.go(isPickup ? 'driver-delivery-flow.html?phase=1' : 'driver-at-delivery.html');
        });
        document.getElementById('btnCloseNavArrived').addEventListener('click', function () {
          CCNav.back('driver-delivery-flow.html');
        });
      }
    }

    render();

    CCShell.init({
      role: 'Courier',
      screenName: o.screenName || 'DriverNavigationScreen',
      currentState: viewState,
      states: [
        { id: 'navigating', label: 'Turn-by-Turn Aktif' },
        { id: 'offroute', label: 'Off-Route Rerouting' },
        { id: 'arrived', label: 'Arrived Card' }
      ],
      onStateChange: function (next) { viewState = next; render(); },
      links: [
        { label: 'Delivery Flow', href: 'driver-delivery-flow.html' },
        { label: 'At Delivery', href: 'driver-at-delivery.html' }
      ]
    });
  }

  global.CCDriverNavScreen = { mount: mountDriverNavigation };
})(window);
