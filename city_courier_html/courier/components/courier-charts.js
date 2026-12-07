/* City Courier — Courier Income Chart & Calendar Widgets (courier_income_chart.dart, courier_income_calendar.dart) */
(function (global) {
  'use strict';

  function renderIncomeChart(container, opts) {
    if (!container) return;
    var o = opts || {};
    var pts = o.points || [];
    var F = global.CCFormat;
    if (!pts.length) {
      container.innerHTML =
        '<div style="background:#FFF;border:1px solid #E2E8F0;border-radius:18px;padding:14px;box-shadow:0 3px 12px rgba(17,24,39,0.04);">' +
          '<div style="font-size:14.5px;font-weight:700;color:#111827;margin-bottom:10px;">' + (o.title || 'Grafik Pendapatan') + '</div>' +
          '<div style="height:128px;background:#F8FAFC;border-radius:12px;display:flex;flex-direction:column;align-items:center;justify-content:center;color:#64748B;gap:6px;">' +
            '<span class="material-icons-round" style="font-size:28px;">bar_chart</span>' +
            '<span style="font-size:12px;">Belum ada transaksi pendapatan pada periode ini</span>' +
          '</div>' +
        '</div>';
      return;
    }

    var maxVal = Math.max.apply(null, pts.map(function (p) { return p.value; }).concat([1000]));
    var activeIdx = o.selectedIndex !== undefined ? o.selectedIndex : pts.reduce(function (best, p, idx, arr) {
      return p.value > arr[best].value ? idx : best;
    }, 0);
    function fmtCompactTick(v) {
      if (v >= 1000000) return (v / 1000000).toFixed(v % 1000000 === 0 ? 0 : 1) + 'jt';
      if (v >= 1000) return Math.round(v / 1000) + 'rb';
      return String(Math.round(v));
    }

    function draw() {
      var active = pts[activeIdx] || pts[0];
      var yTicksHtml = [1, 0.66, 0.33, 0].map(function (ratio) {
        return '<span style="font-size:9px;color:#94A3B8;line-height:1;">' + fmtCompactTick(maxVal * ratio) + '</span>';
      }).join('');
      var gridHtml = [0, 1, 2, 3].map(function () {
        return '<div style="border-top:1px dashed #F1F5F9;width:100%;"></div>';
      }).join('');

      var chartBody = '';
      if (o.useArea) {
        var W = 280, H = 108;
        var stepX = pts.length > 1 ? W / (pts.length - 1) : W;
        var coords = pts.map(function (p, i) {
          return [Math.round(i * stepX), Math.round(H - (p.value / maxVal) * (H - 12))];
        });
        var pathD = coords.map(function (c, i) {
          if (i === 0) return 'M ' + c[0] + ' ' + c[1];
          var prev = coords[i - 1];
          var cx = Math.round((prev[0] + c[0]) / 2);
          return 'C ' + cx + ' ' + prev[1] + ', ' + cx + ' ' + c[1] + ', ' + c[0] + ' ' + c[1];
        }).join(' ');
        var areaD = pathD + ' L ' + coords[coords.length - 1][0] + ' ' + H + ' L 0 ' + H + ' Z';
        var dotsSvg = coords.map(function (c, i) {
          var sel = i === activeIdx;
          return '<circle cx="' + c[0] + '" cy="' + c[1] + '" r="' + (sel ? 5 : 3) + '" fill="' + (sel ? '#FF5A00' : '#FFFFFF') + '" stroke="#FF5A00" stroke-width="2" data-bar-idx="' + i + '" style="cursor:pointer;"/>';
        }).join('');
        var xLabels = pts.map(function (p, i) {
          var sel = i === activeIdx;
          return '<span data-bar-idx="' + i + '" style="font-size:9.5px;font-weight:' + (sel ? '700' : '500') + ';color:' + (sel ? '#FF5A00' : '#64748B') + ';cursor:pointer;">' + p.label + '</span>';
        }).join('');
        chartBody =
          '<div style="flex:1;position:relative;display:flex;flex-direction:column;">' +
            '<div style="position:relative;height:112px;">' +
              '<div style="position:absolute;inset:0;display:flex;flex-direction:column;justify-content:space-between;pointer-events:none;">' + gridHtml + '</div>' +
              '<svg viewBox="0 0 ' + W + ' ' + H + '" preserveAspectRatio="none" style="position:relative;z-index:2;width:100%;height:112px;overflow:visible;">' +
                '<defs><linearGradient id="ccAreaGrad" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#FF5A00" stop-opacity="0.28"/><stop offset="100%" stop-color="#FF5A00" stop-opacity="0.02"/></linearGradient></defs>' +
                '<path d="' + areaD + '" fill="url(#ccAreaGrad)"/><path d="' + pathD + '" fill="none" stroke="#FF5A00" stroke-width="2.5" stroke-linecap="round"/>' + dotsSvg +
              '</svg>' +
            '</div>' +
            '<div style="display:flex;justify-content:space-between;padding-top:5px;">' + xLabels + '</div>' +
          '</div>';
      } else {
        var barsHtml = pts.map(function (p, i) {
          var isSel = i === activeIdx;
          var h = p.value <= 0 ? 4 : Math.max(10, Math.round((p.value / maxVal) * 108));
          var bg = p.value <= 0
            ? '#E2E8F0'
            : (isSel ? (o.selectedColor || 'linear-gradient(180deg,#FF5A00,#FF8C42)') : 'linear-gradient(180deg,#FF9A52,#FFC89E)');
          return '<div data-bar-idx="' + i + '" style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;height:132px;cursor:pointer;">' +
            (o.showTopValues && p.value > 0 ? '<span style="font-size:8.5px;font-weight:700;color:' + (isSel ? '#0095FC' : '#64748B') + ';margin-bottom:2px;">' + fmtCompactTick(p.value) + '</span>' : '') +
            '<div style="width:100%;max-width:26px;height:' + h + 'px;border-radius:6px 6px 2px 2px;background:' + bg + ';transition:height 0.2s ease;"></div>' +
            '<span style="font-size:9.5px;margin-top:5px;font-weight:' + (isSel ? '700' : '500') + ';color:' + (isSel ? '#FF5A00' : '#64748B') + ';">' + p.label + '</span>' +
          '</div>';
        }).join('');
        chartBody =
          '<div style="flex:1;position:relative;display:flex;align-items:flex-end;gap:6px;padding:4px 2px;border-bottom:1px solid #F1F5F9;">' +
            '<div style="position:absolute;left:0;right:0;top:4px;bottom:22px;display:flex;flex-direction:column;justify-content:space-between;pointer-events:none;">' + gridHtml + '</div>' +
            barsHtml +
          '</div>';
      }

      container.innerHTML =
        '<div style="background:#FFF;border:1px solid #E2E8F0;border-radius:18px;padding:14px;box-shadow:0 3px 12px rgba(17,24,39,0.04);">' +
          '<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:12px;">' +
            '<span style="font-size:14.5px;font-weight:700;color:#111827;">' + (o.title || 'Grafik Pendapatan') + '</span>' +
            '<span style="padding:4px 10px;border-radius:10px;background:#FF5A00;color:#FFF;font-size:11px;font-weight:700;">' + active.label + ' • ' + F.formatRupiah(active.value) + '</span>' +
          '</div>' +
          '<div style="display:flex;gap:8px;align-items:stretch;">' +
            '<div style="width:36px;display:flex;flex-direction:column;justify-content:space-between;align-items:flex-end;padding:4px 0 22px;flex-shrink:0;">' + yTicksHtml + '</div>' +
            chartBody +
          '</div>' +
        '</div>';

      container.querySelectorAll('[data-bar-idx]').forEach(function (el) {
        el.addEventListener('click', function () {
          activeIdx = Number(el.getAttribute('data-bar-idx'));
          draw();
        });
      });
    }
    draw();
  }

  function renderIncomeCalendar(container, opts) {
    if (!container) return;
    var o = opts || {};
    var F = global.CCFormat;
    var months = ['Januari 2026','Februari 2026','Maret 2026','April 2026','Mei 2026','Juni 2026'];
    var monthIdx = o.monthIndex !== undefined ? o.monthIndex : 3;
    var selectedDay = o.selectedDay || 9;
    var rangeMode = false;
    var days = [];
    for (var d = 1; d <= 30; d++) {
      var amt = (d === 9 || d === 8 || d === 4 || d === 3 || d === 1) ? 42660 : (d % 4 === 0 ? 14220 : 0);
      days.push({ day: d, amt: amt, orders: amt >= 40000 ? 3 : (amt > 0 ? 1 : 0) });
    }

    function draw() {
      var curDayObj = days[selectedDay - 1] || { day: selectedDay, amt: 0, orders: 0 };
      var cells = days.map(function (it) {
        var isSel = it.day === selectedDay || (rangeMode && it.day >= Math.max(1, selectedDay - 2) && it.day <= selectedDay);
        var isToday = it.day === 9;
        var bg = it.day === selectedDay ? '#FF5A00' : (isSel ? '#FFF4ED' : 'transparent');
        var fg = it.day === selectedDay ? '#FFF' : (isSel ? '#FF5A00' : '#111827');
        return '<button type="button" data-cal-day="' + it.day + '" style="height:40px;border-radius:10px;border:' + (isToday && it.day !== selectedDay ? '1.2px solid #FF5A00' : '1px solid transparent') + ';background:' + bg + ';display:flex;flex-direction:column;align-items:center;justify-content:center;cursor:pointer;">' +
          '<span style="font-size:11.5px;font-weight:700;color:' + fg + ';">' + it.day + '</span>' +
          (it.amt > 0 ? '<span style="font-size:8px;font-weight:700;color:' + (it.day === selectedDay ? '#FFF' : '#16A34A') + ';">' + Math.round(it.amt / 1000) + 'rb</span>' : '') +
        '</button>';
      }).join('');

      container.innerHTML =
        '<div style="background:#FFF;border:1px solid #E2E8F0;border-radius:18px;padding:14px;box-shadow:0 3px 12px rgba(17,24,39,0.04);">' +
          '<div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:8px;">' +
            '<div style="display:flex;align-items:center;gap:6px;">' +
              '<button type="button" data-cal-prev style="width:28px;height:28px;border-radius:8px;background:#F1F5F9;display:flex;align-items:center;justify-content:center;color:#334155;"><span class="material-icons-round" style="font-size:16px;">chevron_left</span></button>' +
              '<span style="font-size:13.5px;font-weight:800;color:#111827;">' + months[monthIdx] + '</span>' +
              '<button type="button" data-cal-next style="width:28px;height:28px;border-radius:8px;background:#F1F5F9;display:flex;align-items:center;justify-content:center;color:#334155;"><span class="material-icons-round" style="font-size:16px;">chevron_right</span></button>' +
            '</div>' +
            '<div style="display:flex;gap:4px;">' +
              '<button type="button" data-cal-mode="' + (rangeMode ? 'single' : 'range') + '" style="padding:4px 8px;border-radius:8px;background:#F1F5F9;color:#475569;font-size:10px;font-weight:700;">' + (rangeMode ? 'Rentang' : 'Satu Tanggal') + '</button>' +
              '<button type="button" data-cal-today style="padding:4px 10px;border-radius:10px;background:#FFF4ED;color:#FF5A00;font-size:10.5px;font-weight:700;">Hari Ini</button>' +
            '</div>' +
          '</div>' +
          '<div style="display:grid;grid-template-columns:repeat(7,1fr);gap:3px;text-align:center;font-size:10px;font-weight:700;color:#64748B;margin-bottom:6px;">' +
            '<span>Sen</span><span>Sel</span><span>Rab</span><span>Kam</span><span>Jum</span><span>Sab</span><span>Min</span>' +
          '</div>' +
          '<div style="display:grid;grid-template-columns:repeat(7,1fr);gap:3px;">' +
            '<span></span><span></span>' + cells +
          '</div>' +
          '<div style="margin-top:10px;padding:10px 12px;border-radius:12px;background:#F8FAFC;border:1px solid #E2E8F0;display:flex;justify-content:space-between;align-items:center;">' +
            '<div style="display:flex;align-items:center;gap:8px;">' +
              '<span class="material-icons-round" style="font-size:18px;color:#FF5A00;">event_available</span>' +
              '<div><div style="font-size:11.5px;font-weight:700;color:#0F172A;">Tanggal ' + selectedDay + ' ' + months[monthIdx].slice(0,3) + ' 2026</div><div style="font-size:10.5px;color:#64748B;">' + curDayObj.orders + ' Order Selesai</div></div>' +
            '</div>' +
            '<span style="font-size:13.5px;font-weight:800;color:#16A34A;">' + F.formatRupiah(curDayObj.amt) + '</span>' +
          '</div>' +
        '</div>';

      container.querySelectorAll('[data-cal-day]').forEach(function (btn) {
        btn.addEventListener('click', function () {
          selectedDay = Number(btn.getAttribute('data-cal-day'));
          draw();
          if (o.onSelectDay) o.onSelectDay(selectedDay);
        });
      });
      var prev = container.querySelector('[data-cal-prev]');
      var next = container.querySelector('[data-cal-next]');
      var tod = container.querySelector('[data-cal-today]');
      var md = container.querySelector('[data-cal-mode]');
      if (prev) prev.addEventListener('click', function () { monthIdx = Math.max(0, monthIdx - 1); draw(); });
      if (next) next.addEventListener('click', function () { monthIdx = Math.min(months.length - 1, monthIdx + 1); draw(); });
      if (tod) tod.addEventListener('click', function () { monthIdx = 3; selectedDay = 9; draw(); });
      if (md) md.addEventListener('click', function () { rangeMode = !rangeMode; draw(); });
    }
    draw();
  }

  global.CCCourierCharts = {
    renderIncomeChart: renderIncomeChart,
    renderIncomeCalendar: renderIncomeCalendar
  };
})(window);
