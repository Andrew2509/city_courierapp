/* City Courier — Modular Navigation, AuthGuard, Clipboard & WhatsApp Helpers */
(function (global) {
  'use strict';

  function go(url) {
    if (!url) return;
    global.location.href = url;
  }

  function replace(url) {
    if (!url) return;
    global.location.replace(url);
  }

  function back(fallbackUrl) {
    if (global.history && global.history.length > 1 && document.referrer) {
      global.history.back();
      return;
    }
    go(fallbackUrl || 'home.html');
  }

  function runWithAuth(callback) {
    var st = global.CCState ? global.CCState.load() : { isLoggedIn: true };
    if (st.isLoggedIn) {
      if (typeof callback === 'function') callback();
      return;
    }
    if (global.CCDialog && global.CCDialog.confirm) {
      global.CCDialog.confirm({
        title: 'Login Diperlukan',
        message: 'Silakan masuk terlebih dahulu untuk menggunakan fitur ini.',
        cancelLabel: 'Batal',
        confirmLabel: 'OK',
        onConfirm: function () {
          go('landing.html');
        }
      });
    } else {
      go('landing.html');
    }
  }

  function copyText(text, label) {
    var val = String(text || '');
    if (global.navigator && global.navigator.clipboard && global.navigator.clipboard.writeText) {
      global.navigator.clipboard.writeText(val).catch(function () {});
    }
    if (global.CCToast) {
      global.CCToast.show((label || 'Teks') + ' disalin ke clipboard!', 'dark');
    }
  }

  function openWhatsApp(phone, role, trackingNumber, contactName) {
    var digits = String(phone || '085234567881').replace(/\D/g, '');
    if (!digits || digits.length < 9) {
      if (global.CCToast) {
        global.CCToast.show('Nomor WhatsApp tidak valid atau belum tersedia.', 'error');
      }
      return;
    }
    if (digits.startsWith('0')) digits = '62' + digits.slice(1);
    if (global.CCToast) {
      global.CCToast.show(
        '[Demo UI] Membuka WhatsApp ke ' + (contactName || role || 'Kontak') + ' (+' + digits + ')' +
          (trackingNumber ? ' • Resi ' + trackingNumber : ''),
        'success'
      );
    }
  }

  global.CCNav = {
    go: go,
    replace: replace,
    back: back,
    runWithAuth: runWithAuth,
    copyText: copyText,
    openWhatsApp: openWhatsApp
  };
})(window);
