/* City Courier — Shared Daftar Kurir UI Components (daftar_kurir_components.dart) */
(function (global) {
  'use strict';

  function renderProgress(currentStep, totalSteps) {
    var total = totalSteps || 4;
    var bars = '';
    for (var i = 0; i < total; i++) {
      var done = i <= currentStep;
      bars += '<span style="display:inline-block;width:24px;height:4px;border-radius:2px;margin-right:' + (i === total - 1 ? 0 : 4) + 'px;background:' + (done ? '#FA880F' : '#E8E8E8') + ';"></span>';
    }
    return '<div style="display:flex;align-items:center;">' + bars + '</div>';
  }

  function renderHeader(opts) {
    var o = opts || {};
    var prog = (o.currentStep !== undefined && o.totalSteps !== undefined)
      ? renderProgress(o.currentStep, o.totalSteps)
      : '';
    var borderCss = o.noBorder ? '' : 'border-bottom:1px solid #E8E8E8;';
    return (
      '<header style="height:56px;background:#FFFFFF;' + borderCss + 'display:flex;align-items:center;justify-content:space-between;padding:0 16px 0 6px;position:relative;flex-shrink:0;">' +
        '<button type="button" class="cc-appbar-btn" style="z-index:2;" onclick="CCNav.back(\'' + (o.backHref || 'profile.html') + '\')" aria-label="Kembali">' +
          '<span class="material-icons-round" style="color:#191B23;">arrow_back</span>' +
        '</button>' +
        '<div style="position:absolute;left:56px;right:56px;text-align:center;font-size:16px;font-weight:600;color:#191B23;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;pointer-events:none;">' + o.title + '</div>' +
        '<div style="z-index:2;display:flex;justify-content:flex-end;">' + prog + '</div>' +
      '</header>'
    );
  }

  function renderBottomCta(label, opts) {
    var o = opts || {};
    return (
      '<div style="background:#F8FAFC;border-top:1px solid #F1F5F9;padding:12px 16px 14px;flex-shrink:0;">' +
        '<button type="button" id="' + (o.id || 'dkNextBtn') + '" class="cc-btn cc-btn--app-orange" style="min-height:46px;border-radius:10px;font-size:14px;font-weight:700;" ' + (o.disabled ? 'disabled' : '') + '>' + (o.leadingIcon ? '<span class="material-icons-round" style="font-size:18px;">' + o.leadingIcon + '</span>' : '') + label + '</button>' +
        (o.secondaryHtml || '') +
      '</div>'
    );
  }

  global.CCDaftarKurirUI = {
    renderProgress: renderProgress,
    renderHeader: renderHeader,
    renderBottomCta: renderBottomCta
  };
})(window);
