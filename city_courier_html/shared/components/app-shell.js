/* City Courier — Desktop-only Dev Rail (never rendered inside the 390px viewport) */
(function (global) {
  'use strict';

  function initShell(opts) {
    var o = opts || {};
    var stage = document.querySelector('.cc-stage');
    if (!stage) return;

    var rail = document.createElement('aside');
    rail.className = 'cc-dev-rail';
    var stateButtonsHtml = (o.states || []).map(function (s) {
      var active = (o.currentState === s.id);
      return '<button type="button" class="cc-dev-btn' + (active ? ' active' : '') + '" data-dev-state="' + s.id + '">' + s.label + '</button>';
    }).join('');

    var linksHtml = (o.links || []).map(function (l) {
      return '<a class="cc-dev-link" href="' + l.href + '"><span class="material-icons-round" style="font-size:13px;">open_in_new</span>' + l.label + '</a>';
    }).join('');

    rail.innerHTML =
      '<div class="cc-dev-rail-title"><span>390px Preview</span><span class="cc-dev-role-badge">' + (o.role || 'Customer') + '</span></div>' +
      '<div class="cc-dev-screen-name">' + (o.screenName || document.title) + '</div>' +
      (stateButtonsHtml ? '<div><div style="font-size:10.5px;color:#94A3B8;margin-bottom:6px;">UI States</div><div class="cc-dev-states">' + stateButtonsHtml + '</div></div>' : '') +
      (linksHtml ? '<div class="cc-dev-links"><div style="font-size:10.5px;color:#94A3B8;margin-bottom:2px;">Navigasi Cepat</div>' + linksHtml + '</div>' : '') +
      '<div class="cc-dev-links"><a class="cc-dev-link" href="../../index.html"><span class="material-icons-round" style="font-size:13px;">apps</span>Hub Semua Halaman (115)</a></div>' +
      '<div class="cc-dev-note">Panel ini hanya tampil di layar desktop (&gt;640px). Pada viewport 390px, hanya tampilan Flutter murni yang ditampilkan.</div>';

    stage.appendChild(rail);

    rail.querySelectorAll('[data-dev-state]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var stId = btn.getAttribute('data-dev-state');
        rail.querySelectorAll('[data-dev-state]').forEach(function (b) { b.classList.remove('active'); });
        btn.classList.add('active');
        if (typeof o.onStateChange === 'function') o.onStateChange(stId);
      });
    });
  }

  global.CCShell = { init: initShell };
})(window);
