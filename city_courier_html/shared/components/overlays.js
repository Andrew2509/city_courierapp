/* City Courier — Reusable Dialogs, Modal Bottom Sheets, PIN Prompt, Vehicle Picker, Time Picker & SnackBar */
(function (global) {
  'use strict';

  var snackTimer = null;

  function getAppRoot() {
    return document.querySelector('.cc-app') || document.body;
  }

  function showToast(message, variant) {
    var root = getAppRoot();
    var existing = root.querySelector('.cc-snackbar');
    if (!existing) {
      existing = document.createElement('div');
      existing.className = 'cc-snackbar';
      root.appendChild(existing);
    }
    existing.className = 'cc-snackbar' + (variant ? ' cc-snackbar--' + variant : '');
    existing.textContent = message;
    existing.classList.add('show');
    if (snackTimer) clearTimeout(snackTimer);
    snackTimer = setTimeout(function () {
      existing.classList.remove('show');
    }, 2800);
  }

  function openBackdrop(isSheet, dismissible) {
    var root = getAppRoot();
    var bd = document.createElement('div');
    bd.className = 'cc-overlay-backdrop' + (isSheet ? ' cc-overlay-backdrop--sheet' : '');
    root.appendChild(bd);
    requestAnimationFrame(function () { bd.classList.add('open'); });

    function close() {
      bd.classList.remove('open');
      setTimeout(function () { if (bd.parentNode) bd.parentNode.removeChild(bd); }, 200);
    }

    if (dismissible !== false) {
      bd.addEventListener('click', function (e) {
        if (e.target === bd) close();
      });
    }
    return { backdrop: bd, close: close };
  }

  function confirmDialog(opts) {
    var o = opts || {};
    var modal = openBackdrop(false, o.barrierDismissible !== false);
    var box = document.createElement('div');
    box.className = 'cc-dialog';
    box.innerHTML =
      '<div class="cc-dialog-title">' + (o.iconHtml || '') + '<span>' + (o.title || 'Konfirmasi') + '</span></div>' +
      '<div class="cc-dialog-body">' + (o.message || '') + '</div>' +
      '<div class="cc-dialog-actions">' +
        (o.hideCancel ? '' : '<button type="button" class="cc-dialog-btn cc-dialog-btn--text" data-act="cancel">' + (o.cancelLabel || 'Batal') + '</button>') +
        '<button type="button" class="cc-dialog-btn ' + (o.danger ? 'cc-dialog-btn--danger' : 'cc-dialog-btn--primary') + '" data-act="confirm">' + (o.confirmLabel || 'OK') + '</button>' +
      '</div>';
    modal.backdrop.appendChild(box);
    var cancelBtn = box.querySelector('[data-act="cancel"]');
    if (cancelBtn) cancelBtn.addEventListener('click', function () { modal.close(); if (o.onCancel) o.onCancel(); });
    box.querySelector('[data-act="confirm"]').addEventListener('click', function () { modal.close(); if (o.onConfirm) o.onConfirm(); });
    return modal;
  }

  function clearCacheDialog(cacheLabel, onCleared) {
    var modal = openBackdrop(false, true);
    var box = document.createElement('div');
    box.className = 'cc-dialog';
    box.innerHTML =
      '<div class="cc-dialog-title">' +
        '<div style="width:40px;height:40px;border-radius:12px;background:rgba(255,90,0,0.12);display:flex;align-items:center;justify-content:center;">' +
          (global.CCIcons ? global.CCIcons.render('clearCache', 22) : '') +
        '</div>' +
        '<span>Bersihkan Cache?</span>' +
      '</div>' +
      '<div style="padding:10px 12px;border-radius:12px;background:#FFF5EE;border:1px solid rgba(255,90,0,0.2);display:flex;align-items:center;gap:8px;margin-bottom:12px;">' +
        (global.CCIcons ? global.CCIcons.render('storageDisk', 18) : '') +
        '<span style="font-size:13px;font-weight:700;color:#0F172A;">Cache saat ini: ' + (cacheLabel || '4.2 MB') + '</span>' +
      '</div>' +
      '<div class="cc-dialog-body">File sementara dan cache gambar akan dihapus untuk menghemat ruang penyimpanan. Sesi login, pesanan aktif, dan saldo City Wallet Anda tetap aman.</div>' +
      '<div class="cc-dialog-actions">' +
        '<button type="button" class="cc-dialog-btn cc-dialog-btn--text" data-act="cancel">Batal</button>' +
        '<button type="button" class="cc-dialog-btn cc-dialog-btn--primary" style="background:#FF5A00;" data-act="confirm">Bersihkan Cache</button>' +
      '</div>';
    modal.backdrop.appendChild(box);
    box.querySelector('[data-act="cancel"]').addEventListener('click', modal.close);
    var okBtn = box.querySelector('[data-act="confirm"]');
    okBtn.addEventListener('click', function () {
      okBtn.disabled = true;
      okBtn.innerHTML = '<span class="cc-spinner cc-spinner--sm cc-spinner--white"></span> Membersihkan...';
      setTimeout(function () {
        modal.close();
        showToast('Cache 4.2 MB berhasil dibersihkan!', 'success');
        if (onCleared) onCleared();
      }, 650);
    });
  }

  function photoLightbox(url, title) {
    var modal = openBackdrop(false, true);
    var box = document.createElement('div');
    box.className = 'cc-dialog';
    box.style.maxWidth = '358px';
    box.style.padding = '14px';
    box.innerHTML =
      '<div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:10px;">' +
        '<span style="font-size:15px;font-weight:700;">' + (title || 'Foto Bukti') + '</span>' +
        '<button type="button" class="cc-appbar-btn" style="width:32px;height:32px;" data-close><span class="material-icons-round" style="font-size:20px;">close</span></button>' +
      '</div>' +
      '<img src="' + url + '" class="cc-lightbox-img" alt="' + (title || 'Foto Bukti') + '" />';
    modal.backdrop.appendChild(box);
    box.querySelector('[data-close]').addEventListener('click', modal.close);
  }

  function openSheet(opts) {
    var o = opts || {};
    var modal = openBackdrop(true, o.dismissible !== false);
    var sheet = document.createElement('div');
    sheet.className = 'cc-sheet' + (o.floating ? ' cc-sheet--floating' : '');
    if (o.maxHeight) sheet.style.maxHeight = o.maxHeight;
    sheet.innerHTML =
      (o.hideHandle ? '' : '<div class="cc-sheet-handle"></div>') +
      '<div class="cc-sheet-body"></div>';
    var body = sheet.querySelector('.cc-sheet-body');
    if (typeof o.content === 'string') body.innerHTML = o.content;
    else if (o.content) body.appendChild(o.content);
    modal.backdrop.appendChild(sheet);
    return { backdrop: modal.backdrop, sheet: sheet, body: body, close: modal.close };
  }

  /* TransactionPinPromptSheet — 6 dot + 3x4 keypad */
  function openPinPrompt(opts) {
    var o = opts || {};
    var pin = '';
    var wrap = document.createElement('div');
    wrap.innerHTML =
      '<div style="display:flex;align-items:center;gap:12px;margin-bottom:10px;">' +
        '<div style="width:40px;height:40px;border-radius:12px;background:#FFF7ED;display:flex;align-items:center;justify-content:center;color:#EC5B13;">' +
          '<span class="material-icons-round">lock_outline</span>' +
        '</div>' +
        '<div style="flex:1;">' +
          '<div style="font-size:16px;font-weight:800;color:#0F172A;">' + (o.title || 'Masukkan PIN Transaksi') + '</div>' +
          '<div style="font-size:12px;color:#64748B;">' + (o.subtitle || 'Masukkan 6 digit PIN untuk mengonfirmasi transaksi ini.') + '</div>' +
        '</div>' +
        '<button type="button" class="cc-appbar-btn" data-pin-close><span class="material-icons-round">close</span></button>' +
      '</div>' +
      '<div class="cc-pin-dots">' + [0,1,2,3,4,5].map(function () { return '<span class="cc-pin-dot"></span>'; }).join('') + '</div>' +
      '<div style="text-align:center;font-size:11px;color:#64748B;margin-bottom:14px;">[Demo UI] Masukkan 6 digit angka PIN apa saja</div>' +
      '<div class="cc-pin-keypad">' +
        ['1','2','3','4','5','6','7','8','9','C','0','back'].map(function (k) {
          var isAlt = k === 'C' || k === 'back';
          var label = k === 'back' ? '<span class="material-icons-round" style="font-size:20px;">backspace</span>' : k;
          return '<button type="button" class="cc-pin-key' + (isAlt ? ' cc-pin-key--alt' : '') + '" data-key="' + k + '">' + label + '</button>';
        }).join('') +
      '</div>';

    var s = openSheet({ content: wrap });
    var dots = wrap.querySelectorAll('.cc-pin-dot');
    function syncDots() {
      for (var i = 0; i < 6; i++) {
        dots[i].classList.toggle('filled', i < pin.length);
      }
    }
    wrap.querySelector('[data-pin-close]').addEventListener('click', function () {
      s.close();
      if (o.onCancel) o.onCancel();
    });
    wrap.querySelectorAll('[data-key]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var k = btn.getAttribute('data-key');
        if (k === 'C') pin = '';
        else if (k === 'back') pin = pin.slice(0, -1);
        else if (pin.length < 6) pin += k;
        syncDots();
        if (pin.length === 6) {
          setTimeout(function () {
            s.close();
            if (o.onComplete) o.onComplete(pin);
          }, 140);
        }
      });
    });
  }

  /* CityCourierVehicleBottomSheet — 5 Fleet Selector */
  function openVehiclePicker(opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var wt = Number(o.shippingWeight) || 1.5;
    var dist = Number(o.distanceKm) || 7.2;
    var l = Number(o.length) || 30;
    var w = Number(o.width) || 20;
    var h = Number(o.height) || 15;
    var selectedId = o.initialVehicle || 'motor';
    var detection = F.detectVehicle(wt, l, w, h);

    var wrap = document.createElement('div');
    function render() {
      var cardsHtml = F.VEHICLES.map(function (v) {
        var check = F.vehicleFits(v, wt, l, w, h);
        var isSel = selectedId === v.id;
        var price = F.calculateVehiclePrice(v.id, dist, wt);
        var dur = F.calculateDurationText(v.id, dist);
        var vIconBg = isSel ? 'rgba(236,91,19,0.15)' : '#F1F5F9';
        var vIconColor = isSel ? '#EC5B13' : '#475569';
        return (
          '<div data-vid="' + v.id + '" style="padding:14px;border-radius:16px;margin-bottom:12px;cursor:' + (check.fits ? 'pointer' : 'not-allowed') + ';opacity:' + (check.fits ? '1' : '0.55') + ';background:' + (isSel ? 'rgba(236,91,19,0.05)' : '#FFFFFF') + ';border:' + (isSel ? '2px solid #EC5B13' : '1px solid #E2E8F0') + ';box-shadow:' + (isSel ? '0 4px 12px rgba(236,91,19,0.08)' : 'none') + ';">' +
            '<div style="display:flex;align-items:flex-start;gap:12px;">' +
              '<div style="width:44px;height:44px;border-radius:12px;background:' + vIconBg + ';color:' + vIconColor + ';display:flex;align-items:center;justify-content:center;flex-shrink:0;">' +
                '<span class="material-icons-round" style="font-size:24px;">' + v.icon + '</span>' +
              '</div>' +
              '<div style="flex:1;min-width:0;">' +
                '<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;">' +
                  '<span style="font-size:15px;font-weight:700;color:#0F172A;">City Courier ' + v.name + '</span>' +
                  '<span style="font-size:15px;font-weight:900;color:#EC5B13;">' + F.formatRupiahCompact(price) + '</span>' +
                '</div>' +
                '<div style="display:flex;align-items:center;justify-content:space-between;gap:6px;margin-top:4px;">' +
                  '<div style="display:flex;align-items:center;gap:5px;flex-wrap:wrap;">' +
                    '<span style="font-size:10px;font-weight:700;padding:2px 6px;border-radius:4px;background:#FFF7ED;color:#EC5B13;">' + v.tagBadge + '</span>' +
                    '<span style="font-size:11px;font-weight:600;color:#475569;">' + dur + '</span>' +
                    '<span style="font-size:11px;color:#64748B;">• ' + v.shortDescription + '</span>' +
                  '</div>' +
                  '<div style="width:20px;height:20px;border-radius:50%;border:' + (isSel ? 'none' : '1.5px solid #CBD5E1') + ';background:' + (isSel ? '#EC5B13' : 'transparent') + ';color:#FFFFFF;display:flex;align-items:center;justify-content:center;flex-shrink:0;">' +
                    (isSel ? '<span class="material-icons-round" style="font-size:14px;">check</span>' : '') +
                  '</div>' +
                '</div>' +
                '<div style="font-size:11px;font-weight:500;color:#64748B;margin-top:3px;">Maks. ' + v.maxWeight + ' kg • ' + v.maxLength + '×' + v.maxWidth + '×' + v.maxHeight + ' cm</div>' +
                (!check.fits ? '<div style="margin-top:6px;font-size:11px;color:#DC2626;display:flex;align-items:center;gap:4px;"><span class="material-icons-round" style="font-size:14px;">info_outline</span>' + check.reasons[0] + '</div>' : '') +
              '</div>' +
            '</div>' +
          '</div>'
        );
      }).join('');

      wrap.innerHTML =
        '<div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:14px;">' +
          '<div>' +
            '<div style="font-size:16px;font-weight:900;letter-spacing:0.5px;color:#0F172A;">PILIH KENDARAAN</div>' +
            '<div style="font-size:12px;font-weight:500;color:#64748B;margin-top:2px;">Jarak ~' + dist.toFixed(1) + ' km • Berat: ' + wt.toFixed(1) + ' kg</div>' +
          '</div>' +
          '<span style="padding:5px 10px;border-radius:20px;background:rgba(236,91,19,0.1);color:#EC5B13;font-size:11px;font-weight:700;">Kurir Instan</span>' +
        '</div>' +
        (detection.isOverCapacity ? '<div style="padding:14px;border-radius:12px;background:#FEF2F2;border:1px solid #FECACA;color:#7F1D1D;font-size:12px;font-weight:600;margin-bottom:12px;">' + detection.message + '</div>' : '') +
        '<div style="max-height:360px;overflow-y:auto;">' + cardsHtml + '</div>' +
        '<div style="padding:10px 12px;border-radius:12px;background:rgba(236,91,19,0.06);border:1px solid rgba(236,91,19,0.2);display:flex;align-items:center;gap:10px;margin:8px 0 14px;">' +
          '<div style="width:32px;height:32px;border-radius:50%;background:rgba(236,91,19,0.12);color:#EC5B13;display:flex;align-items:center;justify-content:center;"><span class="material-icons-round" style="font-size:18px;">local_offer</span></div>' +
          '<div style="flex:1;"><div style="font-size:12px;font-weight:700;color:#0F172A;">Tarif Transparan & Terjangkau</div><div style="font-size:11px;color:#64748B;">Pengiriman instan aman dan bergaransi di dalam kota</div></div>' +
          '<span class="material-icons-round" style="color:#EC5B13;">chevron_right</span>' +
        '</div>' +
        '<button type="button" class="cc-btn cc-btn--primary" style="height:50px;" ' + (detection.isOverCapacity ? 'disabled' : '') + ' data-confirm-vehicle>Lanjut</button>';

      wrap.querySelectorAll('[data-vid]').forEach(function (card) {
        card.addEventListener('click', function () {
          var id = card.getAttribute('data-vid');
          var v = F.getVehicleById(id);
          if (!F.vehicleFits(v, wt, l, w, h).fits) return;
          selectedId = id;
          render();
        });
      });

      var btn = wrap.querySelector('[data-confirm-vehicle]');
      if (btn) {
        btn.addEventListener('click', function () {
          if (detection.isOverCapacity) return;
          var v = F.getVehicleById(selectedId);
          var res = {
            code: v.id,
            vehicleId: v.id,
            spec: v,
            vehicle: v.name,
            vehicle_type: v.id,
            service: 'Instant',
            price: F.calculateVehiclePrice(v.id, dist, wt),
            duration: F.calculateDurationText(v.id, dist)
          };
          s.close();
          if (o.onSelect) o.onSelect(res);
        });
      }
    }
    var s = openSheet({ content: wrap });
    render();
  }

  /* PickupTimeBottomSheet — Day + Slot + 12h Picker */
  function openPickupTimeSheet(opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var day = o.day || 'Hari Ini';
    var slotId = o.slotId || 'slot_2';
    var hour = o.hour || '10';
    var minute = o.minute || '00';
    var period = o.period || 'AM';

    var wrap = document.createElement('div');
    function render() {
      wrap.innerHTML =
        '<div style="display:flex;align-items:center;justify-content:space-between;padding-bottom:12px;border-bottom:1px solid #E2E8F0;margin-bottom:14px;">' +
          '<div style="display:flex;align-items:center;gap:8px;">' +
            '<div style="padding:6px;border-radius:8px;background:rgba(236,91,19,0.1);color:#EC5B13;display:flex;"><span class="material-icons-round" style="font-size:20px;">access_time</span></div>' +
            '<span style="font-size:16px;font-weight:700;color:#0F172A;">' + (o.title || 'Pilih Jadwal Pickup') + '</span>' +
          '</div>' +
          '<button type="button" class="cc-appbar-btn" style="width:32px;height:32px;background:#F1F5F9;" data-close-time><span class="material-icons-round" style="font-size:18px;">close</span></button>' +
        '</div>' +
        '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">' +
          '<span style="font-size:11px;font-weight:700;letter-spacing:1px;color:#64748B;">TANGGAL PICKUP</span>' +
          '<span style="font-size:11px;font-weight:700;color:#EC5B13;">' + (day === 'Besok' ? 'Besok, 08 Desember 2026' : 'Hari Ini, 07 Desember 2026') + '</span>' +
        '</div>' +
        '<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-bottom:14px;">' +
          ['Hari Ini', 'Besok'].map(function (d) {
            var active = day === d;
            return '<button type="button" data-day="' + d + '" style="padding:10px 12px;border-radius:12px;border:' + (active ? '1.5px solid #EC5B13' : '1px solid #E2E8F0') + ';background:' + (active ? 'rgba(236,91,19,0.12)' : '#F8FAFC') + ';text-align:left;cursor:pointer;display:flex;align-items:center;gap:8px;">' +
              '<span class="material-icons-round" style="font-size:18px;color:' + (active ? '#EC5B13' : '#94A3B8') + ';">' + (active ? 'radio_button_checked' : 'radio_button_unchecked') + '</span>' +
              '<div><div style="font-size:12px;font-weight:700;color:' + (active ? '#EC5B13' : '#0F172A') + ';">' + d + '</div>' +
              '<div style="font-size:10px;color:#64748B;margin-top:2px;">' + (d === 'Hari Ini' ? '07 Desember 2026' : '08 Desember 2026') + '</div></div>' +
            '</button>';
          }).join('') +
        '</div>' +
        '<div style="font-size:11px;font-weight:700;letter-spacing:1px;color:#64748B;margin-bottom:8px;">PILIH SLOT WAKTU PICKUP</div>' +
        '<div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:14px;">' +
          F.PICKUP_SLOTS.map(function (sl) {
            var active = slotId === sl.id;
            return '<button type="button" data-slot="' + sl.id + '" style="padding:8px 10px;border-radius:8px;border:' + (active ? '1.5px solid #EC5B13' : '1px solid #E2E8F0') + ';background:' + (active ? 'rgba(236,91,19,0.1)' : '#FFFFFF') + ';font-size:11px;font-weight:' + (active ? '700' : '500') + ';color:' + (active ? '#EC5B13' : '#334155') + ';cursor:pointer;display:inline-flex;align-items:center;gap:4px;"><span class="material-icons-round" style="font-size:14px;">' + (active ? 'check_circle' : 'schedule') + '</span>' + sl.title + '</button>';
          }).join('') +
        '</div>' +
        '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">' +
          '<span style="font-size:11px;font-weight:700;letter-spacing:1px;color:#64748B;">WAKTU SPESIFIK (FORMAT 12 JAM)</span>' +
          '<span style="font-size:9.5px;font-weight:700;padding:2px 8px;border-radius:6px;background:#FFF7ED;color:#EC5B13;">08:00 AM – 07:00 PM</span>' +
        '</div>' +
        '<div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:8px;background:#F8FAFC;border:1px solid #E2E8F0;border-radius:14px;padding:10px;margin-bottom:14px;">' +
          '<div><div style="font-size:10px;font-weight:700;color:#64748B;text-align:center;margin-bottom:4px;">JAM</div><select data-pick="hour" style="width:100%;padding:8px;border-radius:8px;border:1.5px solid rgba(236,91,19,0.35);background:#FFF7ED;font-size:15px;font-weight:700;text-align:center;color:#0F172A;">' +
            ['08','09','10','11','12','01','02','03','04','05','06','07'].map(function (h) { return '<option value="' + h + '"' + (h === hour ? ' selected' : '') + '>' + h + '</option>'; }).join('') +
          '</select></div>' +
          '<div><div style="font-size:10px;font-weight:700;color:#64748B;text-align:center;margin-bottom:4px;">MENIT</div><select data-pick="minute" style="width:100%;padding:8px;border-radius:8px;border:1.5px solid rgba(236,91,19,0.35);background:#FFF7ED;font-size:15px;font-weight:700;text-align:center;color:#0F172A;">' +
            ['00','05','10','15','20','25','30','35','40','45','50','55'].map(function (m) { return '<option value="' + m + '"' + (m === minute ? ' selected' : '') + '>' + m + '</option>'; }).join('') +
          '</select></div>' +
          '<div><div style="font-size:10px;font-weight:700;color:#64748B;text-align:center;margin-bottom:4px;">PERIODE</div><select data-pick="period" style="width:100%;padding:8px;border-radius:8px;border:1.5px solid rgba(236,91,19,0.35);background:#FFF7ED;font-size:15px;font-weight:700;text-align:center;color:#0F172A;">' +
            ['AM','PM'].map(function (p) { return '<option value="' + p + '"' + (p === period ? ' selected' : '') + '>' + p + '</option>'; }).join('') +
          '</select></div>' +
        '</div>' +
        '<div style="padding:10px 12px;border-radius:12px;background:rgba(236,91,19,0.06);border:1px solid rgba(236,91,19,0.2);display:flex;align-items:center;gap:8px;margin-bottom:14px;">' +
          '<span class="material-icons-round" style="color:#EC5B13;font-size:18px;">check_circle_outline</span>' +
          '<div><div style="font-size:11.5px;font-weight:700;color:#0F172A;">Pickup Dijadwalkan</div><div style="font-size:12px;color:#475569;">' + (day === 'Besok' ? '08 Desember 2026' : '07 Desember 2026') + ', ' + hour + ':' + minute + ' ' + period + '</div></div>' +
        '</div>' +
        '<button type="button" class="cc-btn cc-btn--primary" data-confirm-time>Konfirmasi Jadwal Pickup</button>';

      wrap.querySelector('[data-close-time]').addEventListener('click', s.close);
      wrap.querySelectorAll('[data-day]').forEach(function (b) {
        b.addEventListener('click', function () { day = b.getAttribute('data-day'); render(); });
      });
      wrap.querySelectorAll('[data-slot]').forEach(function (b) {
        b.addEventListener('click', function () {
          slotId = b.getAttribute('data-slot');
          var parts = F.PICKUP_SLOTS.filter(function (x) { return x.id === slotId; })[0];
          if (parts) {
            var tp = parts.timeOnly.split(' ');
            var hm = tp[0].split(':');
            hour = hm[0]; minute = hm[1]; period = tp[1];
          }
          render();
        });
      });
      wrap.querySelector('[data-pick="hour"]').addEventListener('change', function (e) { hour = e.target.value; render(); });
      wrap.querySelector('[data-pick="minute"]').addEventListener('change', function (e) { minute = e.target.value; render(); });
      wrap.querySelector('[data-pick="period"]').addEventListener('change', function (e) { period = e.target.value; render(); });
      wrap.querySelector('[data-confirm-time]').addEventListener('click', function () {
        var timeText = hour + ':' + minute + ' ' + period;
        s.close();
        if (o.onConfirm) o.onConfirm({ day: day, timeText: timeText, formattedTime: timeText, slotId: slotId, displayFull: day + ', ' + timeText });
      });
    }
    var s = openSheet({ content: wrap });
    render();
  }

  global.CCToast = { show: showToast };
  global.CCDialog = { confirm: confirmDialog, clearCache: clearCacheDialog, photoLightbox: photoLightbox };
  global.CCSheet = {
    open: openSheet,
    pinPrompt: openPinPrompt,
    vehiclePicker: openVehiclePicker,
    pickupTime: openPickupTimeSheet
  };
})(window);
