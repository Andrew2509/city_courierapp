/* City Courier — Interactive OSM Map Helper (Leaflet + Resilient Offline Vector Fallback) */
(function (global) {
  'use strict';

  var SURABAYA_CENTER = [-7.2575, 112.7521];
  var SIDOARJO_PICKUP = [-7.3502, 112.7420];
  var SUKOLILO_DEST = [-7.2985, 112.7852];
  var DEFAULT_ROUTE = [
    [-7.3502, 112.7420],
    [-7.3450, 112.7510],
    [-7.3340, 112.7595],
    [-7.3210, 112.7660],
    [-7.3095, 112.7755],
    [-7.2985, 112.7852]
  ];

  function renderVectorFallback(el, opts) {
    var o = opts || {};
    var routeSvg = o.hideRoute ? '' :
      '<svg viewBox="0 0 390 300" preserveAspectRatio="none" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:2;">' +
        '<path d="M 60 245 L 145 210 L 175 160 L 235 130 L 280 90 L 325 58" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>' +
        '<path d="M 60 245 L 145 210 L 175 160 L 235 130 L 280 90 L 325 58" fill="none" stroke="' + (o.routeColor || '#2563EB') + '" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>' +
        (o.traffic ? '<path d="M 175 160 L 235 130" fill="none" stroke="#F97316" stroke-width="6" stroke-linecap="round"/>' : '') +
      '</svg>';

    var markersHtml = (o.markers || []).map(function (m, idx) {
      var left = m.x !== undefined ? m.x : (22 + idx * 45) + '%';
      var top = m.y !== undefined ? m.y : (70 - idx * 24) + '%';
      return '<div style="position:absolute;left:' + left + ';top:' + top + ';transform:translate(-50%,-50%);z-index:4;display:flex;flex-direction:column;align-items:center;">' +
        (m.label ? '<span style="background:' + (m.labelBg || '#1976D2') + ';color:#FFF;font-size:10px;font-weight:700;padding:2px 6px;border-radius:6px;margin-bottom:3px;box-shadow:0 2px 4px rgba(0,0,0,0.25);">' + m.label + '</span>' : '') +
        (m.html || '<div style="width:28px;height:28px;border-radius:50%;background:' + (m.color || '#EC5B13') + ';border:2.5px solid #FFF;box-shadow:0 2px 6px rgba(0,0,0,0.3);display:flex;align-items:center;justify-content:center;color:#FFF;"><span class="material-icons-round" style="font-size:16px;">' + (m.icon || 'location_on') + '</span></div>') +
      '</div>';
    }).join('');

    el.innerHTML =
      '<div class="cc-map-fallback-canvas"></div>' +
      '<svg viewBox="0 0 390 300" preserveAspectRatio="none" style="position:absolute;inset:0;width:100%;height:100%;opacity:0.55;pointer-events:none;z-index:1;">' +
        '<path d="M0 90 Q120 75 240 95 T390 80" fill="none" stroke="#FFFFFF" stroke-width="7"/>' +
        '<path d="M0 190 Q160 175 390 205" fill="none" stroke="#FCD34D" stroke-width="5"/>' +
        '<path d="M120 0 L135 300 M265 0 L245 300" fill="none" stroke="#FFFFFF" stroke-width="6"/>' +
        '<text x="148" y="108" fill="#64748B" font-size="10" font-weight="600" font-family="Roboto,sans-serif">Jl. Ahmad Yani</text>' +
        '<text x="208" y="218" fill="#64748B" font-size="10" font-weight="600" font-family="Roboto,sans-serif">Wedoro • Waru</text>' +
        '<text x="255" y="48" fill="#64748B" font-size="10" font-weight="600" font-family="Roboto,sans-serif">Sukolilo</text>' +
      '</svg>' +
      routeSvg + markersHtml;
  }

  function ensureLeafletStacking() {
    if (document.getElementById('cc-leaflet-isolation')) return;
    var st = document.createElement('style');
    st.id = 'cc-leaflet-isolation';
    st.textContent = '.leaflet-container { z-index: 1 !important; isolation: isolate; }';
    document.head.appendChild(st);
  }

  function createMap(containerId, opts) {
    ensureLeafletStacking();
    var el = typeof containerId === 'string' ? document.getElementById(containerId) : containerId;
    if (!el) return null;
    var o = opts || {};

    if (typeof global.L === 'undefined') {
      renderVectorFallback(el, o);
      return {
        isFallback: true,
        zoomIn: function () {},
        zoomOut: function () {},
        setView: function () {},
        recenter: function () {},
        setStyle: function () {}
      };
    }

    el.innerHTML = '';
    var map = global.L.map(el, {
      zoomControl: false,
      attributionControl: false,
      dragging: o.interactive !== false,
      scrollWheelZoom: o.interactive !== false
    }).setView(o.center || SURABAYA_CENTER, o.zoom || 13);

    var osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    var voyagerUrl = 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
    var tileLayer = global.L.tileLayer(o.style === 'voyager' ? voyagerUrl : osmUrl, {
      maxZoom: 19
    }).addTo(map);

    if (!o.hideRoute) {
      var pts = o.route || DEFAULT_ROUTE;
      global.L.polyline(pts, { color: '#FFFFFF', weight: 9, opacity: 0.92 }).addTo(map);
      global.L.polyline(pts, { color: o.routeColor || '#2563EB', weight: 5.5, opacity: 0.96 }).addTo(map);
      if (o.traffic && pts.length >= 2) {
        var mid = Math.max(0, Math.floor((pts.length - 1) / 2));
        global.L.polyline([pts[mid], pts[mid + 1]], { color: '#F97316', weight: 6, opacity: 0.96 }).addTo(map);
      }
      if (o.fitRoute && pts.length > 1) {
        map.fitBounds(pts, { padding: [36, 36] });
      }
    }

    (o.markers || []).forEach(function (m) {
      var icon = global.L.divIcon({
        className: 'cc-leaflet-pin',
        html: m.html || ('<div style="display:flex;flex-direction:column;align-items:center;transform:translate(-50%,-85%);">' +
          (m.label ? '<span style="background:' + (m.labelBg || '#1976D2') + ';color:#FFF;font-size:10px;font-weight:700;padding:2px 6px;border-radius:6px;margin-bottom:3px;white-space:nowrap;box-shadow:0 2px 4px rgba(0,0,0,0.25);">' + m.label + '</span>' : '') +
          '<div style="width:30px;height:30px;border-radius:50%;background:' + (m.color || '#EC5B13') + ';border:2.5px solid #FFF;box-shadow:0 2px 6px rgba(0,0,0,0.3);display:flex;align-items:center;justify-content:center;color:#FFF;"><span class="material-icons-round" style="font-size:16px;">' + (m.icon || 'location_on') + '</span></div>' +
        '</div>'),
        iconSize: [0, 0]
      });
      var pos = m.latlng || (m.lat !== undefined && m.lng !== undefined ? [m.lat, m.lng] : SURABAYA_CENTER);
      var mk = global.L.marker(pos, { icon: icon }).addTo(map);
      if (m.onClick) mk.on('click', m.onClick);
    });

    if (o.onMoveEnd) {
      map.on('moveend', function () {
        var c = map.getCenter();
        o.onMoveEnd({ lat: c.lat, lng: c.lng });
      });
    }
    if (o.onClick) {
      map.on('click', function (ev) {
        o.onClick({ lat: ev.latlng.lat, lng: ev.latlng.lng });
      });
    }

    return {
      map: map,
      isFallback: false,
      zoomIn: function () { map.zoomIn(); },
      zoomOut: function () { map.zoomOut(); },
      setView: function (latlng, z) { map.setView(latlng, z || 15); },
      recenter: function () {
        if (!o.hideRoute && (o.route || DEFAULT_ROUTE).length > 1) {
          map.fitBounds(o.route || DEFAULT_ROUTE, { padding: [36, 36] });
        } else {
          map.setView(o.center || SURABAYA_CENTER, o.zoom || 14);
        }
      },
      setStyle: function (styleName) {
        tileLayer.setUrl(styleName === 'voyager' ? voyagerUrl : osmUrl);
      }
    };
  }

  global.CCMaps = {
    SURABAYA_CENTER: SURABAYA_CENTER,
    SIDOARJO_PICKUP: SIDOARJO_PICKUP,
    SUKOLILO_DEST: SUKOLILO_DEST,
    DEFAULT_ROUTE: DEFAULT_ROUTE,
    createMap: createMap
  };
})(window);
