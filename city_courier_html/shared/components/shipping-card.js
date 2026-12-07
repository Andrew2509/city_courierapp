/* City Courier — Shared CourierReviewSection & ShippingCardWidget */
(function (global) {
  'use strict';

  function renderReviewSection(container, opts) {
    if (!container) return;
    var o = opts || {};
    var rating = o.initialRating || 0;
    var submitted = o.submitted || null;
    var labels = { 1: 'Sangat Kurang', 2: 'Kurang Memuaskan', 3: 'Cukup Baik', 4: 'Baik', 5: 'Sangat Memuaskan' };

    function draw() {
      if (submitted) {
        var stars = [1,2,3,4,5].map(function (i) {
          return '<span class="material-icons-round" style="font-size:20px;color:' + (i <= submitted.rating ? '#F59E0B' : '#CBD5E1') + ';">' + (i <= submitted.rating ? 'star' : 'star_border') + '</span>';
        }).join('');
        container.innerHTML =
          '<div class="cc-card" style="padding:16px;">' +
            '<div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:10px;">' +
              '<span style="font-size:14.5px;font-weight:800;color:#111827;">Ulasan Anda</span>' +
              '<span style="padding:4px 9px;border-radius:20px;background:#DCFCE7;color:#15803D;font-size:10.5px;font-weight:700;display:inline-flex;align-items:center;gap:4px;"><span class="material-icons-round" style="font-size:13px;">check_circle</span>Ulasan Terkirim</span>' +
            '</div>' +
            '<div style="display:flex;align-items:center;gap:6px;margin-bottom:8px;">' + stars + '<span style="font-size:12.5px;font-weight:800;color:#111827;margin-left:4px;">' + submitted.rating + ' / 5</span></div>' +
            (submitted.comment ? '<div style="padding:10px;border-radius:10px;background:#F8FAFC;font-size:12px;color:#334155;line-height:1.4;">' + submitted.comment + '</div>' : '') +
          '</div>';
        return;
      }

      var starBtns = [1,2,3,4,5].map(function (i) {
        return '<button type="button" data-rev-star="' + i + '" style="background:none;border:none;padding:2px 4px;cursor:pointer;color:' + (i <= rating ? '#F59E0B' : '#CBD5E1') + ';"><span class="material-icons-round" style="font-size:34px;">' + (i <= rating ? 'star' : 'star_border') + '</span></button>';
      }).join('');

      container.innerHTML =
        '<div class="cc-card" style="padding:16px;">' +
          '<div style="font-size:14.5px;font-weight:800;color:#111827;">Beri Nilai Kurir</div>' +
          '<div style="font-size:11.5px;color:#64748B;margin-top:2px;margin-bottom:10px;">Bagaimana pengalaman pengantaran kurir Anda?</div>' +
          '<div style="display:flex;align-items:center;gap:10px;margin-bottom:10px;">' +
            '<img src="../../assets/images/kurir_avatar_default.png" alt="Kurir" style="width:40px;height:40px;border-radius:50%;object-fit:cover;border:1px solid #E2E8F0;" />' +
            '<div><div style="font-size:13.5px;font-weight:800;color:#111827;">' + (o.courierName || 'Princenton Andrew B Masrikat') + '</div><div style="font-size:11px;color:#64748B;">Mitra City Courier</div></div>' +
          '</div>' +
          '<div style="display:flex;justify-content:center;">' + starBtns + '</div>' +
          (rating ? '<div style="text-align:center;font-size:12px;font-weight:700;color:#FF5A00;margin-top:2px;">' + labels[rating] + '</div>' : '') +
          '<textarea id="ccReviewNote" rows="3" placeholder="Tulis komentar tambahan (opsional)..." style="width:100%;margin-top:10px;padding:12px;border-radius:12px;border:1px solid #E2E8F0;background:#F8FAFC;font-size:13px;outline:none;resize:none;"></textarea>' +
          '<button type="button" id="ccSubmitReview" class="cc-btn" style="margin-top:10px;min-height:44px;border-radius:12px;background:' + (rating ? '#FF5A00' : '#E2E8F0') + ';color:' + (rating ? '#FFF' : '#94A3B8') + ';" ' + (rating ? '' : 'disabled') + '>Kirim Ulasan</button>' +
        '</div>';

      container.querySelectorAll('[data-rev-star]').forEach(function (b) {
        b.addEventListener('click', function () {
          rating = Number(b.getAttribute('data-rev-star'));
          draw();
        });
      });
      var btn = container.querySelector('#ccSubmitReview');
      if (btn) {
        btn.addEventListener('click', function () {
          if (!rating) return;
          var txt = (container.querySelector('#ccReviewNote').value || '').trim();
          submitted = { rating: rating, comment: txt };
          global.CCToast.show('[Demo UI] Terima kasih! Ulasan Anda berhasil disimpan.', 'success');
          draw();
        });
      }
    }
    draw();
  }

  function renderShippingCard(item, opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var badgeStyle = {
      delivered: 'background:#DCFCE7;color:#15803D;',
      cancelled: 'background:#FEE2E2;color:#DC2626;',
      pending: 'background:#FFF7ED;color:#EA580C;',
      active: 'background:#E0F2FE;color:#0284C7;'
    }[item.badgeType || 'active'];

    return (
      '<div style="background:#FFF;border:1px solid #E2E8F0;border-radius:16px;margin-bottom:10px;box-shadow:0 3px 8px rgba(0,0,0,0.03);overflow:hidden;">' +
        '<div style="padding:10px 14px;display:flex;align-items:center;justify-content:space-between;">' +
          '<div><div style="font-size:10.5px;font-weight:500;color:#64748B;">No. Resi</div><div style="font-size:13.5px;font-weight:700;color:#111827;">' + item.resi + '</div></div>' +
          '<span style="padding:4px 9px;border-radius:20px;font-size:10.5px;font-weight:700;' + badgeStyle + '">' + item.statusLabel + '</span>' +
        '</div>' +
        '<div style="height:1px;background:#F1F5F9;"></div>' +
        '<div style="padding:10px 14px;display:flex;gap:10px;">' +
          '<div style="width:16px;display:flex;flex-direction:column;align-items:center;padding-top:3px;">' +
            '<span class="material-icons-round" style="font-size:13px;color:#EC5B13;">radio_button_checked</span>' +
            '<div style="width:1px;flex:1;background:#E2E8F0;margin:2px 0;"></div>' +
            '<span class="material-icons-round" style="font-size:15px;color:#0095FC;">location_on</span>' +
          '</div>' +
          '<div style="flex:1;min-width:0;">' +
            '<div style="font-size:11px;color:#64748B;">Pengirim</div>' +
            '<div style="font-size:12.5px;font-weight:600;color:#111827;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin-bottom:6px;">' + item.origin + '</div>' +
            '<div style="font-size:11px;color:#64748B;">Penerima</div>' +
            '<div style="font-size:12.5px;font-weight:600;color:#111827;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + item.dest + '</div>' +
          '</div>' +
        '</div>' +
        '<div style="height:1px;background:#F1F5F9;"></div>' +
        '<div style="padding:10px 14px 12px;display:flex;align-items:center;justify-content:space-between;gap:8px;">' +
          '<div>' +
            (item.cost ? '<div style="font-size:13.5px;font-weight:800;color:#111827;">' + F.formatRupiah(item.cost) + '</div>' : '') +
            '<div style="display:flex;align-items:center;gap:4px;font-size:11px;font-weight:500;color:#64748B;margin-top:2px;"><span class="material-icons-outlined" style="font-size:12.5px;">calendar_today</span>' + item.date + '</div>' +
          '</div>' +
          '<div style="display:flex;align-items:center;gap:6px;">' +
            (item.reviewBadge ? '<button type="button" data-ship-detail="' + item.resi + '" style="height:34px;padding:0 10px;border-radius:10px;border:1px solid #FCD34D;background:#FFFBEB;color:#D97706;font-size:11.5px;font-weight:700;cursor:pointer;">' + item.reviewBadge + '</button>' : '') +
            '<button type="button" data-ship-detail="' + item.resi + '" style="height:34px;padding:0 16px;border-radius:10px;border:none;background:#EC5B13;color:#FFF;font-size:12.5px;font-weight:700;cursor:pointer;">' + (o.actionLabel || 'Detail') + '</button>' +
          '</div>' +
        '</div>' +
      '</div>'
    );
  }

  global.CCWidgets = {
    renderReviewSection: renderReviewSection,
    renderShippingCard: renderShippingCard
  };
})(window);
