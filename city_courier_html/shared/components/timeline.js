/* City Courier — ShipmentTimelineWidget, TrackingProgressBar & TrackingTimelineWidget */
(function (global) {
  'use strict';

  function renderProgressBar(activeIndex, isCancelled) {
    var steps = ['Dibuat', 'Dijemput', 'Perjalanan', 'Diterima'];
    var html = '<div style="display:flex;align-items:flex-start;justify-content:space-between;padding:4px 0;">';
    steps.forEach(function (label, idx) {
      var done = !isCancelled && idx < activeIndex;
      var current = !isCancelled && idx === activeIndex;
      var circleStyle = (done || current)
        ? 'background:#4CAF50;color:#FFFFFF;' + (current ? 'box-shadow:0 0 0 3px rgba(76,175,80,0.22);' : '')
        : 'background:#E2E8F0;color:#94A3B8;';
      var icon = (done || current)
        ? '<span class="material-icons-round" style="font-size:13px;">check</span>'
        : '<span style="width:6px;height:6px;border-radius:50%;background:#94A3B8;"></span>';
      var line = idx < 3
        ? '<div style="flex:1;height:3px;border-radius:2px;margin-top:11px;background:' + (!isCancelled && idx < activeIndex ? '#4CAF50' : '#E2E8F0') + ';"></div>'
        : '';
      html +=
        '<div style="display:flex;flex-direction:column;align-items:center;min-width:56px;">' +
          '<div style="width:24px;height:24px;border-radius:50%;display:flex;align-items:center;justify-content:center;' + circleStyle + '">' + icon + '</div>' +
          '<span style="font-size:10px;margin-top:6px;font-weight:' + (current ? '700' : '500') + ';color:' + ((done || current) ? '#111827' : '#64748B') + ';">' + label + '</span>' +
        '</div>' + line;
    });
    html += '</div>';
    return html;
  }

  function renderTimeline(items, opts) {
    var o = opts || {};
    if (!items || !items.length) {
      return '<div style="padding:16px 12px;border-radius:12px;background:#F8FAFC;border:1px solid #E2E8F0;text-align:center;font-size:12.5px;color:#64748B;">' + (o.emptyMessage || 'Belum ada riwayat pengiriman.') + '</div>';
    }
    return items.map(function (it, idx) {
      var isLast = idx === items.length - 1;
      var st = it.state || (it.active ? 'active' : 'completed');
      var descText = it.description || it.subtitle || '';
      var photoSnippet = it.photoHtml || (it.proofUrl ? '<div style="margin-top:8px;padding:6px 8px;border-radius:8px;background:#F0FDF4;border:1px solid #BBF7D0;display:flex;align-items:center;gap:8px;"><img src="' + it.proofUrl + '" alt="Bukti" style="width:44px;height:44px;border-radius:6px;object-fit:cover;" /><span style="font-size:11px;font-weight:600;color:#15803D;">Foto Bukti Pengiriman</span></div>' : '');
      var dotHtml = '';
      var badgeHtml = '';
      var cardWrapStart = '';
      var cardWrapEnd = '';
      var lineColor = '#93C5FD';
      if (st === 'completed') {
        dotHtml = '<div style="width:24px;height:24px;border-radius:50%;background:#16A34A;color:#FFF;display:flex;align-items:center;justify-content:center;"><span class="material-icons-round" style="font-size:14px;">check</span></div>';
        badgeHtml = '<span style="padding:2px 8px;border-radius:999px;background:#ECFDF5;border:1px solid #BBF7D0;color:#16A34A;font-size:9.5px;font-weight:700;">Selesai</span>';
        lineColor = '#16A34A';
      } else if (st === 'active') {
        dotHtml = '<div style="width:28px;height:28px;border-radius:50%;background:#FF5A00;border:3px solid #FFEDD5;box-shadow:0 2px 8px rgba(255,90,0,0.28);color:#FFF;display:flex;align-items:center;justify-content:center;"><span class="material-icons-round" style="font-size:13px;">local_shipping</span></div>';
        badgeHtml = '<span style="padding:2px 8px;border-radius:999px;background:#FFF7ED;border:1px solid #FED7AA;color:#FF5A00;font-size:9.5px;font-weight:700;">Sedang Berlangsung</span>';
        cardWrapStart = '<div style="padding:10px;border-radius:12px;background:#FFF7ED;border:1px solid #FED7AA;">';
        cardWrapEnd = '</div>';
        lineColor = 'linear-gradient(180deg,#FF5A00,#93C5FD)';
      } else if (st === 'cancelled') {
        dotHtml = '<div style="width:26px;height:26px;border-radius:50%;background:#DC2626;border:3px solid #FECACA;color:#FFF;display:flex;align-items:center;justify-content:center;"><span class="material-icons-round" style="font-size:14px;">priority_high</span></div>';
        badgeHtml = '<span style="padding:2px 8px;border-radius:999px;background:#FEF2F2;border:1px solid #FECACA;color:#DC2626;font-size:9.5px;font-weight:700;">Dibatalkan</span>';
        cardWrapStart = '<div style="padding:10px;border-radius:12px;background:#FEF2F2;border:1px solid #FECACA;">';
        cardWrapEnd = '</div>';
        lineColor = '#FCA5A5';
      } else {
        dotHtml = '<div style="width:22px;height:22px;border-radius:50%;background:#EFF6FF;border:2px solid #0095FC;display:flex;align-items:center;justify-content:center;"><span style="width:6px;height:6px;border-radius:50%;background:#0095FC;"></span></div>';
        badgeHtml = '<span style="padding:2px 8px;border-radius:999px;background:#EFF6FF;border:1px solid #BFDBFE;color:#0095FC;font-size:9.5px;font-weight:700;">Berikutnya</span>';
      }

      return (
        '<div style="display:flex;gap:10px;">' +
          '<div style="width:30px;display:flex;flex-direction:column;align-items:center;flex-shrink:0;">' +
            '<div style="height:28px;display:flex;align-items:center;justify-content:center;">' + dotHtml + '</div>' +
            (!isLast ? '<div style="width:2.5px;flex:1;min-height:18px;margin:3px 0;background:' + lineColor + ';border-radius:2px;"></div>' : '') +
          '</div>' +
          '<div style="flex:1;padding-bottom:' + (isLast ? '2' : '16') + 'px;">' +
            cardWrapStart +
              '<div style="display:flex;align-items:center;justify-content:space-between;gap:6px;flex-wrap:wrap;">' +
                '<span style="font-size:' + (st === 'active' ? '13' : '12.5') + 'px;font-weight:' + (st === 'upcoming' ? '600' : '800') + ';color:' + (st === 'upcoming' ? '#334155' : (st === 'cancelled' ? '#991B1B' : '#111827')) + ';">' + it.title + '</span>' +
                badgeHtml +
              '</div>' +
              (descText ? '<div style="font-size:11.5px;line-height:1.4;color:' + (st === 'cancelled' ? '#7F1D1D' : '#475569') + ';margin-top:4px;">' + descText + '</div>' : '') +
              (it.time ? '<div style="display:flex;align-items:center;gap:4px;font-size:10.5px;font-weight:600;color:' + (st === 'active' ? '#C2410C' : '#64748B') + ';margin-top:5px;"><span class="material-icons-round" style="font-size:12px;">schedule</span>' + it.time + '</div>' : (st === 'upcoming' ? '<div style="font-size:10px;font-style:italic;color:#0095FC;margin-top:4px;">Belum dimulai</div>' : '')) +
              photoSnippet +
            cardWrapEnd +
          '</div>' +
        '</div>'
      );
    }).join('');
  }

  global.CCTimeline = {
    renderProgressBar: renderProgressBar,
    render: renderTimeline
  };
})(window);
