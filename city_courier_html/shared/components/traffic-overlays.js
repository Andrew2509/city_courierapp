/* City Courier — Traffic Overlay Widgets (traffic_overlay_widgets.dart) */
(function (global) {
  'use strict';

  function renderFloatingControls(opts) {
    var o = opts || {};
    var enabled = o.enabled !== false;
    var showLegend = !!o.showLegend;
    var count = o.incidentCount || 0;
    return (
      '<div style="display:flex;flex-direction:column;align-items:flex-start;gap:6px;">' +
        '<div style="display:flex;flex-wrap:wrap;gap:6px;align-items:center;">' +
          '<button type="button" data-traffic-toggle style="display:inline-flex;align-items:center;gap:6px;padding:6px 10px;border-radius:24px;cursor:pointer;border:1.3px solid ' + (enabled ? '#FA880F' : '#E2E8F0') + ';background:' + (enabled ? '#0F172A' : '#FFFFFF') + ';color:' + (enabled ? '#FFFFFF' : '#1E293B') + ';font-size:11px;font-weight:700;box-shadow:0 4px 10px rgba(0,0,0,0.12);">' +
            '<span class="material-icons-round" style="font-size:15px;color:' + (enabled ? '#FA880F' : '#475569') + ';">traffic</span>' +
            '<span>' + (enabled ? 'Lalu Lintas ON' : 'Lalu Lintas') + '</span>' +
            (count > 0 && enabled ? '<span style="padding:1px 6px;border-radius:10px;background:#DC2626;color:#FFF;font-size:9.5px;font-weight:800;">' + count + '</span>' : '') +
          '</button>' +
          (enabled ? '<button type="button" data-traffic-legend style="display:inline-flex;align-items:center;gap:4px;padding:6px 10px;border-radius:20px;border:1px solid #E2E8F0;background:#FFFFFF;color:#0F172A;font-size:11px;font-weight:700;cursor:pointer;box-shadow:0 4px 10px rgba(0,0,0,0.08);"><span class="material-icons-round" style="font-size:14px;color:#64748B;">info_outline</span>Legenda</button>' : '') +
        '</div>' +
        (showLegend ?
          '<div style="background:rgba(255,255,255,0.95);border:1px solid #E2E8F0;border-radius:14px;padding:6px 10px;display:flex;align-items:center;gap:10px;box-shadow:0 4px 12px rgba(0,0,0,0.1);">' +
            [['Lancar','#16A34A'],['Mulai padat','#EAB308'],['Padat','#F97316'],['Macet','#DC2626']].map(function (it) {
              return '<span style="display:inline-flex;align-items:center;gap:4px;font-size:10.5px;font-weight:700;color:#1E293B;"><span style="width:9px;height:9px;border-radius:50%;background:' + it[1] + ';"></span>' + it[0] + '</span>';
            }).join('') +
          '</div>' : '') +
      '</div>'
    );
  }

  function showRouteAlternativesSheet(onSelect) {
    var routes = [
      { idx: 0, label: 'Rute Utama (Jl. Ahmad Yani)', time: '25 mnt', dist: '10.7 km', delay: '+4 mnt', recommended: false, active: true, color: '#F97316', status: 'Padat' },
      { idx: 1, label: 'Rute Alternatif (Via Tol Waru)', time: '19 mnt', dist: '12.1 km', delay: 'Lancar', recommended: true, active: false, color: '#16A34A', status: 'Lancar', saved: 'Hemat 6 mnt' }
    ];
    var wrap = document.createElement('div');
    wrap.innerHTML =
      '<div style="font-size:16px;font-weight:800;color:#0F172A;margin-bottom:4px;">Bandingkan Rute Alternatif</div>' +
      '<div style="font-size:12px;color:#64748B;margin-bottom:14px;">Analisis kondisi lalu lintas terkini menuju tujuan.</div>' +
      routes.map(function (r) {
        return '<div style="padding:14px;border-radius:14px;margin-bottom:10px;border:1.5px solid ' + (r.recommended ? '#16A34A' : (r.active ? '#2196F3' : '#E2E8F0')) + ';background:' + (r.recommended ? '#F0FDF4' : '#F8FAFC') + ';">' +
          '<div style="display:flex;align-items:center;justify-content:space-between;gap:8px;">' +
            '<div style="font-size:14px;font-weight:700;color:#0F172A;">' + r.label + '</div>' +
            (r.saved ? '<span style="padding:3px 8px;border-radius:999px;background:#DCFCE7;color:#15803D;font-size:10px;font-weight:800;">' + r.saved + '</span>' :
              '<span style="padding:3px 8px;border-radius:999px;background:#EFF6FF;color:#2563EB;font-size:10px;font-weight:800;">Rute Aktif</span>') +
          '</div>' +
          '<div style="display:flex;align-items:center;gap:12px;margin-top:6px;">' +
            '<span style="font-size:15px;font-weight:800;color:#0F7B4A;">' + r.time + '</span>' +
            '<span style="font-size:12px;color:#64748B;">' + r.dist + ' • ' + r.delay + '</span>' +
            '<span style="margin-left:auto;display:inline-flex;align-items:center;gap:4px;font-size:11px;font-weight:700;color:' + r.color + ';"><span style="width:7px;height:7px;border-radius:50%;background:' + r.color + ';"></span>' + r.status + '</span>' +
          '</div>' +
          (r.recommended ? '<button type="button" data-use-route="' + r.idx + '" class="cc-btn" style="background:#0F7B4A;color:#FFF;margin-top:10px;min-height:40px;border-radius:10px;">Gunakan Rute Ini</button>' : '') +
        '</div>';
      }).join('');

    var s = global.CCSheet.open({ content: wrap });
    wrap.querySelectorAll('[data-use-route]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        s.close();
        global.CCToast.show('Beralih ke Rute Alternatif (Via Tol Waru)', 'success');
        if (onSelect) onSelect(routes[1]);
      });
    });
  }

  function showRoadIncidentReportSheet(onReported) {
    var types = [
      { id: 'jam', label: 'Macet Parah', icon: 'traffic', color: '#DC2626' },
      { id: 'accident', label: 'Kecelakaan', icon: 'car_crash', color: '#DC2626' },
      { id: 'road_closed', label: 'Jalan Ditutup', icon: 'block', color: '#991B1B' },
      { id: 'road_works', label: 'Perbaikan Jalan', icon: 'construction', color: '#F97316' },
      { id: 'flooding', label: 'Banjir', icon: 'water_damage', color: '#2563EB' }
    ];
    var wrap = document.createElement('div');
    wrap.innerHTML =
      '<div style="display:flex;align-items:center;gap:8px;margin-bottom:6px;">' +
        '<span class="material-icons-round" style="color:#EA580C;font-size:22px;">report_problem</span>' +
        '<span style="font-size:16px;font-weight:800;color:#0F172A;">Laporkan Insiden Jalan</span>' +
      '</div>' +
      '<div style="font-size:12px;color:#64748B;margin-bottom:14px;">Pilih kondisi lalu lintas di sekitar posisi Anda saat ini.</div>' +
      '<div style="display:flex;flex-wrap:wrap;gap:8px;">' +
        types.map(function (t) {
          return '<button type="button" data-inc="' + t.id + '" style="display:inline-flex;align-items:center;gap:6px;padding:10px 14px;border-radius:12px;border:1px solid ' + t.color + '44;background:' + t.color + '14;color:' + t.color + ';font-size:13px;font-weight:700;cursor:pointer;">' +
            '<span class="material-icons-round" style="font-size:18px;">' + t.icon + '</span>' + t.label +
          '</button>';
        }).join('') +
      '</div>';

    var s = global.CCSheet.open({ content: wrap });
    wrap.querySelectorAll('[data-inc]').forEach(function (b) {
      b.addEventListener('click', function () {
        var lbl = b.textContent.trim();
        s.close();
        global.CCToast.show('[Demo UI] Laporan "' + lbl + '" ditandai di peta.', 'success');
        if (onReported) onReported(lbl);
      });
    });
  }

  global.CCTraffic = {
    renderFloatingControls: renderFloatingControls,
    showRouteAlternativesSheet: showRouteAlternativesSheet,
    showRoadIncidentReportSheet: showRoadIncidentReportSheet
  };
})(window);
