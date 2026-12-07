/* City Courier — Customer Floating BottomNavBar & FloatingActiveOrderWidget */
(function (global) {
  'use strict';

  function renderBottomNav(activeIndex) {
    var items = [
      { idx: 0, label: 'Home', icon: 'home', href: 'home.html', auth: false },
      { idx: 1, label: 'Riwayat', icon: 'history', href: 'shipping-history.html', auth: true },
      { idx: 2, label: 'Profile', icon: 'person_outline', href: 'profile.html', auth: true }
    ];
    return (
      '<nav class="cc-customer-bottom-nav" aria-label="Navigasi Customer">' +
        items.map(function (it) {
          var active = it.idx === activeIndex;
          return '<button type="button" class="cc-customer-nav-item' + (active ? ' active' : '') + '" data-cnav="' + it.idx + '" data-href="' + it.href + '" data-auth="' + it.auth + '">' +
            '<span class="material-icons-round">' + it.icon + '</span>' +
            '<span class="cc-customer-nav-label">' + it.label + '</span>' +
          '</button>';
        }).join('') +
      '</nav>'
    );
  }

  function bindBottomNav(root, activeIndex) {
    (root || document).querySelectorAll('[data-cnav]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var idx = Number(btn.getAttribute('data-cnav'));
        if (idx === activeIndex) return;
        var href = btn.getAttribute('data-href');
        var needAuth = btn.getAttribute('data-auth') === 'true';
        if (needAuth) {
          global.CCNav.runWithAuth(function () { global.CCNav.go(href); });
        } else {
          global.CCNav.go(href);
        }
      });
    });
  }

  function renderFloatingActiveOrder(container, order, expanded) {
    if (!container) return;
    if (!order || !order.is_active || order.is_delivered || order.awaiting_payment || order.status_raw === 'cancelled') {
      container.innerHTML = '';
      return;
    }

    var isExp = expanded !== false;
    var hasCourier = order.has_courier !== false;
    var step = Number(order.step !== undefined ? order.step : 1);
    var dotColor = '#10B981';
    var badgeBg = hasCourier ? '#ECFDF5' : '#FFF7ED';
    var badgeText = hasCourier ? '#059669' : '#C2410C';
    var badgeBorder = hasCourier ? '#A7F3D0' : '#FED7AA';

    if (!isExp) {
      container.innerHTML =
        '<div style="position:absolute;bottom:100px;left:16px;right:16px;z-index:35;background:#FFF;border-radius:22px;border:1px solid #E2E8F0;box-shadow:0 4px 14px rgba(0,0,0,0.08);padding:8px 12px;display:flex;align-items:center;gap:12px;">' +
          '<div style="position:relative;flex-shrink:0;cursor:pointer;" data-fao-expand>' +
            (hasCourier
              ? '<img src="../../assets/images/kurir_avatar_default.png" alt="Kurir" style="width:36px;height:36px;border-radius:50%;object-fit:cover;border:1px solid #E2E8F0;" />'
              : '<div style="width:36px;height:36px;border-radius:10px;background:#FFF7ED;border:1px solid #FFEDD5;display:flex;align-items:center;justify-content:center;color:#EA580C;"><span class="material-icons-round" style="font-size:19px;">local_shipping</span></div>') +
            '<span style="position:absolute;top:-2px;right:-2px;width:10px;height:10px;border-radius:50%;background:' + dotColor + ';border:1.5px solid #FFF;"></span>' +
          '</div>' +
          '<div style="flex:1;min-width:0;cursor:pointer;" data-fao-expand>' +
            '<div style="display:flex;align-items:center;gap:6px;">' +
              '<span style="font-size:13.5px;font-weight:700;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + order.courier_name + '</span>' +
              '<span style="padding:2px 6px;border-radius:10px;background:' + badgeBg + ';color:' + badgeText + ';font-size:10.5px;font-weight:700;flex-shrink:0;">' + order.estimated_time + '</span>' +
            '</div>' +
            '<div style="font-size:11.5px;color:#64748B;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + order.courier_vehicle + '</div>' +
          '</div>' +
          '<button type="button" data-fao-track style="background:transparent;border:none;color:#EA580C;font-size:13px;font-weight:700;display:inline-flex;align-items:center;gap:2px;cursor:pointer;">Lihat <span class="material-icons-round" style="font-size:18px;">chevron_right</span></button>' +
        '</div>';
    } else {
      function stepDot(done, active) {
        if (active) {
          return '<div style="width:14px;height:14px;border-radius:50%;background:#FFEDD5;border:1.2px solid #FED7AA;display:flex;align-items:center;justify-content:center;"><span style="width:8px;height:8px;border-radius:50%;background:#EA580C;"></span></div>';
        }
        if (done) {
          return '<div style="width:11px;height:11px;border-radius:50%;background:#EA580C;display:flex;align-items:center;justify-content:center;"><span style="width:3.5px;height:3.5px;border-radius:50%;background:#FFF;"></span></div>';
        }
        return '<div style="width:10px;height:10px;border-radius:50%;background:#CBD5E1;"></div>';
      }

      container.innerHTML =
        '<div style="position:absolute;bottom:100px;left:16px;right:16px;z-index:35;background:#FFF;border-radius:16px;border:1px solid #E2E8F0;box-shadow:0 4px 14px rgba(0,0,0,0.07);padding:8px 12px;">' +
          '<div style="display:flex;align-items:center;justify-content:space-between;gap:6px;">' +
            '<div style="display:flex;align-items:center;gap:5px;min-width:0;">' +
              '<span style="display:inline-flex;align-items:center;gap:4px;padding:2px 6px;border-radius:10px;background:' + badgeBg + ';border:1px solid ' + badgeBorder + ';font-size:10px;font-weight:700;color:' + badgeText + ';"><span style="width:5px;height:5px;border-radius:50%;background:' + dotColor + ';"></span>' + order.status + '</span>' +
              '<span style="font-size:10px;font-weight:500;color:#475569;">Tiba ' + order.estimated_time + '</span>' +
            '</div>' +
            '<div style="display:flex;align-items:center;gap:5px;">' +
              '<button type="button" data-fao-copy style="background:none;border:none;display:inline-flex;align-items:center;gap:3px;font-size:10.5px;font-weight:700;color:#0F172A;cursor:pointer;">' + order.order_id + '<span class="material-icons-round" style="font-size:11.5px;color:#94A3B8;">content_copy</span></button>' +
              '<button type="button" data-fao-collapse style="background:none;border:none;color:#94A3B8;cursor:pointer;display:flex;"><span class="material-icons-round" style="font-size:17px;">keyboard_arrow_down</span></button>' +
            '</div>' +
          '</div>' +
          '<div style="display:flex;align-items:center;gap:8px;margin-top:5px;">' +
            '<div style="position:relative;flex-shrink:0;">' +
              '<img src="../../assets/images/kurir_avatar_default.png" alt="Kurir" style="width:32px;height:32px;border-radius:50%;object-fit:cover;border:1px solid #E2E8F0;" />' +
              '<span style="position:absolute;bottom:-1px;right:-1px;width:12px;height:12px;border-radius:50%;background:#EA580C;border:1.5px solid #FFF;color:#FFF;display:flex;align-items:center;justify-content:center;"><span class="material-icons-round" style="font-size:7px;">priority_high</span></span>' +
            '</div>' +
            '<div style="flex:1;min-width:0;">' +
              '<div style="font-size:12.5px;font-weight:700;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + order.courier_name + '</div>' +
              '<div style="font-size:10.5px;color:#64748B;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + order.courier_vehicle + '</div>' +
            '</div>' +
            '<button type="button" class="cc-wa-btn" style="width:30px;height:30px;" data-fao-wa title="Hubungi Kurir via WhatsApp"><i class="fab fa-whatsapp" style="font-size:15px;"></i></button>' +
          '</div>' +
          '<div style="margin-top:5px;padding:3.5px 8px;border-radius:7px;background:#F8FAFC;display:flex;align-items:center;gap:5px;">' +
            '<span class="material-icons-round" style="font-size:12px;color:#EA580C;">access_time</span>' +
            '<span style="font-size:10px;font-weight:500;color:#334155;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + order.status_message + '</span>' +
          '</div>' +
          '<div style="margin-top:5px;">' +
            '<div style="display:flex;align-items:center;padding:0 12px;">' +
              stepDot(step >= 1, step === 0) +
              '<div style="flex:1;height:2px;background:' + (step >= 1 ? '#EA580C' : '#E2E8F0') + ';"></div>' +
              stepDot(step >= 2, step === 1) +
              '<div style="flex:1;height:2px;background:' + (step >= 2 ? '#EA580C' : '#E2E8F0') + ';"></div>' +
              stepDot(step >= 2, step === 2) +
            '</div>' +
            '<div style="display:flex;justify-content:space-between;margin-top:3px;font-size:9.5px;">' +
              '<span style="font-weight:' + (step === 0 ? '700' : '500') + ';color:' + (step === 0 ? '#EA580C' : '#475569') + ';">Jemput Paket</span>' +
              '<span style="font-weight:' + (step === 1 ? '700' : '500') + ';color:' + (step === 1 ? '#EA580C' : '#64748B') + ';">Dalam Perjalanan</span>' +
              '<span style="font-weight:' + (step >= 2 ? '700' : '500') + ';color:' + (step >= 2 ? '#EA580C' : '#94A3B8') + ';">Terkirim</span>' +
            '</div>' +
          '</div>' +
          '<button type="button" data-fao-track style="width:100%;height:31px;margin-top:6px;border-radius:10px;border:none;background:#EA580C;color:#FFF;font-size:11.5px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:4px;cursor:pointer;">Lihat Live Tracking <span class="material-icons-round" style="font-size:16px;">chevron_right</span></button>' +
        '</div>';
    }

    var expandEls = container.querySelectorAll('[data-fao-expand]');
    expandEls.forEach(function (el) { el.addEventListener('click', function () { renderFloatingActiveOrder(container, order, true); }); });
    var colBtn = container.querySelector('[data-fao-collapse]');
    if (colBtn) colBtn.addEventListener('click', function () { renderFloatingActiveOrder(container, order, false); });
    var copyBtn = container.querySelector('[data-fao-copy]');
    if (copyBtn) copyBtn.addEventListener('click', function () { global.CCNav.copyText(order.order_id, 'Nomor resi ' + order.order_id); });
    var waBtn = container.querySelector('[data-fao-wa]');
    if (waBtn) waBtn.addEventListener('click', function () { global.CCNav.openWhatsApp(order.courier_phone, 'Kurir', order.order_id, order.courier_name); });
    container.querySelectorAll('[data-fao-track]').forEach(function (el) {
      el.addEventListener('click', function () { global.CCNav.go('tracking-detail.html?resi=' + encodeURIComponent(order.order_id)); });
    });
  }

  global.CCCustomerNav = {
    render: renderBottomNav,
    bind: bindBottomNav,
    renderFloatingOrder: renderFloatingActiveOrder
  };
})(window);
