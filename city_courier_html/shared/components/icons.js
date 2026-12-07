/* City Courier — Exact Vector Icons (44 CourierIconKind + WalletHeroIllustration + PaymentBrandLogo)
   Directly ported from lib/widgets/common/city_courier_icon.dart, wallet_ui_components.dart & payment_brand_logo.dart */
(function (global) {
  'use strict';

  var ORANGE = '#F38922';
  var TEAL = '#14B0A6';
  var NAVY = '#1B3139';
  var CREAM = '#FAD49B';
  var SKIN = '#F9C18E';
  var WHITE = '#FFFFFF';
  var CORAL = '#EF4444';

  function attrs(baseEl, extra) {
    return baseEl.replace('/>', ' ' + extra + '/>');
  }

  function renderStickerSvg(parts, size) {
    var shadow = '<g transform="translate(0, 0.75)">' + parts.map(function (p) {
      return attrs(p.el, 'fill="rgba(0,0,0,0.14)" stroke="rgba(0,0,0,0.14)" stroke-width="3.8" stroke-linecap="round" stroke-linejoin="round"');
    }).join('') + '</g>';

    var halo = '<g>' + parts.map(function (p) {
      return attrs(p.el, 'fill="#FFFFFF" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"');
    }).join('') + '</g>';

    var bodies = '<g>' + parts.map(function (p) {
      return attrs(p.el, 'fill="' + p.fill + '" stroke="' + NAVY + '" stroke-width="1.35" stroke-linecap="round" stroke-linejoin="round"') + (p.details || '');
    }).join('') + '</g>';

    return '<svg viewBox="0 0 24 24" width="' + size + '" height="' + size + '" aria-hidden="true" style="display:block;flex-shrink:0;">' + shadow + halo + bodies + '</svg>';
  }

  function renderLineSvg(content, size, color) {
    var ink = color || '#1B3139';
    return '<svg viewBox="0 0 24 24" width="' + size + '" height="' + size + '" fill="none" stroke="' + ink + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="display:block;flex-shrink:0;">' + content + '</svg>';
  }

  function sLine(x1, y1, x2, y2, color, w) {
    return '<line x1="' + x1 + '" y1="' + y1 + '" x2="' + x2 + '" y2="' + y2 + '" stroke="' + (color || NAVY) + '" stroke-width="' + (w || 1.3) + '" stroke-linecap="round"/>';
  }
  function sPath(d, fill, stroke, w) {
    return '<path d="' + d + '" fill="' + (fill || 'none') + '" stroke="' + (stroke || 'none') + '" stroke-width="' + (w || 1.3) + '" stroke-linecap="round" stroke-linejoin="round"/>';
  }
  function sCircle(cx, cy, r, fill, stroke, w) {
    return '<circle cx="' + cx + '" cy="' + cy + '" r="' + r + '" fill="' + (fill || 'none') + '" stroke="' + (stroke || 'none') + '" stroke-width="' + (w || 1.2) + '"/>';
  }
  function sRect(x, y, w, h, rx, fill, stroke, sw) {
    return '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" rx="' + (rx || 0) + '" fill="' + (fill || 'none') + '" stroke="' + (stroke || 'none') + '" stroke-width="' + (sw || 1.2) + '"/>';
  }

  var STICKERS = {
    avatarUser: function () {
      return [
        {
          el: '<path d="M5 20 C5.6 15.2 8.6 14 12 14 C15.4 14 18.4 15.2 19 20 Z"/>',
          fill: ORANGE,
          details: sPath('M9.4 14.3 L12 16.9 L14.6 14.3', 'none', WHITE, 1.2)
        },
        {
          el: '<circle cx="12" cy="8.8" r="3.9"/>',
          fill: SKIN,
          details:
            sPath('M8.3 8.6 C8.3 5.2 15.7 5.2 15.7 8.4 C14 7.2 10.6 7.2 8.3 8.6 Z', NAVY) +
            sCircle(10.6, 9.2, 0.5, NAVY) +
            sCircle(13.4, 9.2, 0.5, NAVY) +
            sPath('M10.7 10.7 Q12 11.7 13.3 10.7', 'none', NAVY, 1.0)
        }
      ];
    },
    cameraEdit: function () {
      return [
        {
          el: '<path d="M4.6 8.2 L7.8 8.2 L9.2 5.8 L14.8 5.8 L16.2 8.2 L19.4 8.2 Q20.6 8.2 20.6 9.4 L20.6 17.6 Q20.6 18.8 19.4 18.8 L4.6 18.8 Q3.4 18.8 3.4 17.6 L3.4 9.4 Q3.4 8.2 4.6 8.2 Z"/>',
          fill: ORANGE,
          details: sCircle(17.4, 10.6, 0.9, TEAL)
        },
        {
          el: '<circle cx="12" cy="13.5" r="3.3"/>',
          fill: TEAL,
          details: sCircle(12, 13.5, 1.4, WHITE)
        }
      ];
    },
    wallet: function () {
      return [
        { el: '<rect x="6" y="4.4" width="11.6" height="4.6" rx="1.8"/>', fill: TEAL },
        { el: '<rect x="3.8" y="7.2" width="16" height="11.8" rx="2.8"/>', fill: ORANGE },
        {
          el: '<rect x="14.4" y="11.1" width="6" height="4.2" rx="1.8"/>',
          fill: CREAM,
          details: sCircle(16.6, 13.2, 0.95, NAVY)
        }
      ];
    },
    topup: function () {
      return [
        {
          el: '<rect x="4" y="5.2" width="15" height="13.6" rx="3.5"/>',
          fill: ORANGE,
          details: sLine(6.8, 9.2, 12.4, 9.2, CREAM, 1.5)
        },
        {
          el: '<circle cx="15.8" cy="15.2" r="4.5"/>',
          fill: TEAL,
          details: sLine(15.8, 13, 15.8, 17.4, WHITE, 1.7) + sLine(13.6, 15.2, 18, 15.2, WHITE, 1.7)
        }
      ];
    },
    withdraw: function () {
      return [
        {
          el: '<rect x="4.2" y="11.4" width="15.6" height="8" rx="2.8"/>',
          fill: ORANGE,
          details: sLine(7.2, 16, 16.8, 16, CREAM, 1.4)
        },
        {
          el: '<path d="M12 4.2 L16.6 9 L13.8 9 L13.8 13.2 L10.2 13.2 L10.2 9 L7.4 9 Z"/>',
          fill: TEAL
        }
      ];
    },
    refund: function () {
      return [
        {
          el: '<rect x="6.6" y="7.6" width="10.8" height="10.6" rx="2.4"/>',
          fill: ORANGE,
          details: sPath('M10.6 7.6 L10.6 11.4 L12 10.4 L13.4 11.4 L13.4 7.6 Z', CREAM)
        },
        {
          el: '<circle cx="16.6" cy="8" r="4.1"/>',
          fill: TEAL,
          details:
            sPath('M18.44 9.01 A2.1 2.1 0 1 1 16.57 5.90', 'none', WHITE, 1.3) +
            sPath('M14.5 6.4 L14.8 8.1 L16.4 7.6', 'none', WHITE, 1.2)
        }
      ];
    },
    receiptHistory: function () {
      return [
        {
          el: '<path d="M6 4 L18 4 L18 19.8 L16 18.2 L14 19.8 L12 18.2 L10 19.8 L8 18.2 L6 19.8 Z"/>',
          fill: WHITE,
          details:
            sRect(6.6, 4.6, 10.8, 3.6, 0, ORANGE) +
            sLine(8.4, 11.2, 15.6, 11.2, NAVY, 1.3) +
            sLine(8.4, 14.2, 14.2, 14.2, TEAL, 1.3)
        }
      ];
    },
    unpaidBill: function () {
      return [
        {
          el: '<rect x="4" y="6.2" width="14.8" height="11.4" rx="2.8"/>',
          fill: ORANGE,
          details:
            sRect(4.6, 8.6, 13.6, 2.6, 0, NAVY) +
            sLine(6.8, 14.2, 11.6, 14.2, CREAM, 1.5)
        },
        {
          el: '<circle cx="16.8" cy="16" r="4"/>',
          fill: TEAL,
          details:
            sLine(16.8, 13.8, 16.8, 16, WHITE, 1.4) +
            sLine(16.8, 16, 18.2, 16.8, WHITE, 1.4)
        }
      ];
    },
    confirmedOrder: function () {
      return [
        {
          el: '<path d="M6.2 4.4 L14.6 4.4 L17.8 7.6 L17.8 19.6 L6.2 19.6 Z"/>',
          fill: ORANGE,
          details:
            sPath('M14.6 4.4 L14.6 7.6 L17.8 7.6 Z', TEAL, NAVY, 1.2) +
            sLine(8.8, 10, 14.8, 10, NAVY, 1.3) +
            sPath('M9.2 14.4 L11.3 16.5 L15.2 12.4', 'none', NAVY, 1.6)
        }
      ];
    },
    pickupBox: function () {
      return [
        {
          el: '<rect x="4.6" y="6.8" width="14.8" height="12" rx="2.6"/>',
          fill: ORANGE,
          details:
            sPath('M10.3 6.8 L10.3 11.4 L12 10.1 L13.7 11.4 L13.7 6.8 Z', TEAL, NAVY, 1.2) +
            sRect(13.8, 14.2, 3.6, 2.6, 0, 'none', NAVY, 1.1)
        }
      ];
    },
    inTransit: function () {
      return [
        {
          el: '<path d="M14.2 9 L18.4 9 L20.6 12.6 L20.6 15.8 L14.2 15.8 Z"/>',
          fill: TEAL,
          details: sPath('M15.6 10.3 L18 10.3 L19.4 12.5 L15.6 12.5 Z', WHITE)
        },
        {
          el: '<rect x="3.8" y="6.8" width="10.8" height="9" rx="2"/>',
          fill: ORANGE,
          details: sRect(4.4, 7.4, 9.6, 1.8, 0, TEAL)
        },
        { el: '<circle cx="7.6" cy="16.8" r="2.2"/>', fill: WHITE, details: sCircle(7.6, 16.8, 0.9, NAVY) },
        { el: '<circle cx="17.4" cy="16.8" r="2.2"/>', fill: WHITE, details: sCircle(17.4, 16.8, 0.9, NAVY) }
      ];
    },
    deliveredCheck: function () {
      return [
        {
          el: '<rect x="4.2" y="6.8" width="14" height="11.8" rx="2.4"/>',
          fill: ORANGE,
          details: sRect(9.8, 7.2, 2.8, 3.2, 0, CREAM)
        },
        {
          el: '<circle cx="16.6" cy="15.6" r="4.2"/>',
          fill: TEAL,
          details: sPath('M14.7 15.6 L16.1 17 L18.7 14.2', 'none', WHITE, 1.55)
        }
      ];
    },
    cancelledOrder: function () {
      return [
        { el: '<rect x="4.2" y="6.8" width="14" height="11.8" rx="2.4"/>', fill: ORANGE },
        {
          el: '<circle cx="16.6" cy="15.6" r="4.1"/>',
          fill: CORAL,
          details: sLine(15, 14, 18.2, 17.2, WHITE, 1.5) + sLine(18.2, 14, 15, 17.2, WHITE, 1.5)
        }
      ];
    },
    locationPin: function () {
      return [
        { el: '<ellipse cx="12" cy="18.8" rx="5.2" ry="1.6"/>', fill: ORANGE },
        { el: '<path d="M12 19 C6.6 14 5.8 11 5.8 9 C5.8 5.6 8.6 3.2 12 3.2 C15.4 3.2 18.2 5.6 18.2 9 C18.2 11 17.4 14 12 19 Z"/>', fill: ORANGE },
        { el: '<circle cx="12" cy="9.1" r="3.1"/>', fill: TEAL, details: sCircle(12, 9.1, 1.3, WHITE) }
      ];
    },
    securityShield: function () {
      return [
        { el: '<path d="M12 3.4 L18.6 6 L18.6 11.4 C18.6 15.6 15.6 18.8 12 20.6 C8.4 18.8 5.4 15.6 5.4 11.4 L5.4 6 Z"/>', fill: TEAL },
        {
          el: '<path d="M12 6 L16.2 7.8 L16.2 11.5 C16.2 14.4 14.3 16.5 12 17.8 C9.7 16.5 7.8 14.4 7.8 11.5 L7.8 7.8 Z"/>',
          fill: ORANGE,
          details: sPath('M9.8 11.8 L11.4 13.4 L14.6 10', 'none', WHITE, 1.55)
        }
      ];
    },
    courierPartner: function () {
      return [
        { el: '<path d="M4.6 19.8 C5.2 15.2 8.2 14.2 11.4 14.2 C14.6 14.2 17.6 15.2 18.2 19.8 Z"/>', fill: ORANGE },
        { el: '<circle cx="11.4" cy="9.4" r="3.4"/>', fill: SKIN },
        { el: '<path d="M7.6 8.4 C7.8 5 14.8 5 15 8.4 L16.8 8.4 L16.8 9.5 L7.6 9.5 Z"/>', fill: TEAL },
        {
          el: '<rect x="13.6" y="13.8" width="6.4" height="6" rx="1.6"/>',
          fill: CREAM,
          details: sRect(16, 14.2, 1.6, 2, 0, TEAL)
        }
      ];
    },
    dailyReward: function () {
      return [
        { el: '<rect x="4.8" y="10.6" width="14.4" height="9.2" rx="2"/>', fill: ORANGE },
        {
          el: '<rect x="3.8" y="7.6" width="16.4" height="3.2" rx="1.6"/>',
          fill: TEAL,
          details: sRect(10.6, 8, 2.8, 11.4, 0, CREAM) + sLine(10.6, 8, 10.6, 19.4, NAVY, 1.15) + sLine(13.4, 8, 13.4, 19.4, NAVY, 1.15)
        },
        { el: '<path d="M12 7.6 C9.4 3.8 6.4 5.2 8 7.6 L16 7.6 C17.6 5.2 14.6 3.8 12 7.6 Z"/>', fill: CREAM }
      ];
    },
    privacyPolicy: function () {
      return [
        {
          el: '<rect x="4.8" y="4" width="11.4" height="14.8" rx="2.2"/>',
          fill: ORANGE,
          details: sLine(7.4, 8.2, 13.6, 8.2, NAVY, 1.3) + sLine(7.4, 11.4, 12.2, 11.4, NAVY, 1.3)
        },
        {
          el: '<rect x="12.6" y="13.4" width="7.2" height="6.4" rx="1.8"/>',
          fill: TEAL,
          details: sPath('M14.2 12.3 A2 2.1 0 0 1 18.2 12.3', 'none', NAVY, 1.35) + sCircle(16.2, 16.5, 0.9, WHITE)
        }
      ];
    },
    helpCenter: function () {
      return [
        {
          el: '<path d="M6.2 4.4 L17.8 4.4 Q20 4.4 20 6.6 L20 14.6 Q20 16.8 17.8 16.8 L9.4 16.8 L5.2 19.8 L5.8 16.6 Q4 16.2 4 14.6 L4 6.6 Q4 4.4 6.2 4.4 Z"/>',
          fill: WHITE,
          details: sPath('M9.6 8.8 C9.6 6.8 14.4 6.8 14.4 9.2 C14.4 10.8 12 11 12 12.3', 'none', ORANGE, 1.7) + sCircle(12, 14.4, 0.95, TEAL)
        }
      ];
    },
    hourglass: function () {
      return [
        {
          el: '<path d="M7.4 5.2 L16.6 5.2 L13.2 12 L16.6 18.8 L7.4 18.8 L10.8 12 Z"/>',
          fill: CREAM,
          details: sPath('M8.4 18.4 L15.6 18.4 L12 14 Z', ORANGE)
        },
        { el: '<rect x="6" y="3.6" width="12" height="2" rx="1"/>', fill: TEAL },
        { el: '<rect x="6" y="18.4" width="12" height="2" rx="1"/>', fill: TEAL }
      ];
    },
    editProfile: function () {
      return [
        { el: '<path d="M4.4 19.4 C5 15.4 7.8 14.2 10.6 14.2 C13.4 14.2 15.8 15.4 16.4 19.4 Z"/>', fill: ORANGE },
        {
          el: '<circle cx="10.4" cy="8.6" r="3.4"/>',
          fill: SKIN,
          details: sPath('M7.2 8.4 C7.4 5.2 13.4 5.2 13.6 8.4 C12 7.2 8.8 7.2 7.2 8.4 Z', NAVY)
        },
        { el: '<path d="M13.2 19.8 L13.9 16.5 L18.6 11.8 L20.6 13.8 L15.9 18.5 Z"/>', fill: TEAL }
      ];
    },
    language: function () {
      return [
        {
          el: '<rect x="4" y="4.4" width="10" height="9.8" rx="2.4"/>',
          fill: ORANGE,
          details: sLine(6.8, 11.4, 9, 6.8, WHITE, 1.3) + sLine(11.2, 11.4, 9, 6.8, WHITE, 1.3) + sLine(7.5, 9.8, 10.5, 9.8, WHITE, 1.3)
        },
        {
          el: '<rect x="9.8" y="9.8" width="10.2" height="9.8" rx="2.4"/>',
          fill: TEAL,
          details: sLine(12.4, 12.8, 17.4, 12.8, WHITE, 1.25) + sLine(14.9, 11.5, 14.9, 12.8, WHITE, 1.25) + sPath('M16.6 12.8 C15.8 15.6 14 17 12.6 17.6', 'none', WHITE, 1.25)
        }
      ];
    },
    notification: function () {
      return [
        {
          el: '<path d="M12 4.4 C8.2 4.4 6.8 7.6 6.8 11.4 L5.6 15.4 L4.4 16.8 L19.6 16.8 L18.4 15.4 L17.2 11.4 C17.2 7.6 15.8 4.4 12 4.4 Z"/>',
          fill: ORANGE,
          details: sPath('M9.7 17.2 A2.4 2.2 0 0 0 14.3 17.2', 'none', NAVY, 1.45)
        },
        { el: '<circle cx="17.2" cy="6.8" r="2.5"/>', fill: TEAL }
      ];
    },
    rateApp: function () {
      var pts = [];
      for (var i = 0; i < 10; i++) {
        var r = i % 2 === 0 ? 8.2 : 3.9;
        var a = -Math.PI / 2 + i * Math.PI / 5;
        pts.push((i === 0 ? 'M' : 'L') + (12 + r * Math.cos(a)).toFixed(2) + ' ' + (12.4 + r * Math.sin(a)).toFixed(2));
      }
      pts.push('Z');
      return [{ el: '<path d="' + pts.join(' ') + '"/>', fill: ORANGE, details: sCircle(12, 12.2, 1.9, CREAM) }];
    },
    clearCache: function () {
      return [
        {
          el: '<path d="M11 9.6 L15.4 12.6 L11.6 19.4 L4.4 16 Z"/>',
          fill: ORANGE,
          details: sLine(8.2, 14.4, 7.2, 17.2, NAVY, 1.15) + sLine(10.6, 15.4, 9.6, 18.2, NAVY, 1.15)
        },
        { el: '<path d="M12.8 10.6 L18 4.4 L19.4 5.6 L14.2 11.8 Z"/>', fill: TEAL },
        { el: '<circle cx="17.8" cy="16.4" r="1.8"/>', fill: TEAL }
      ];
    },
    website: function () {
      return [
        {
          el: '<circle cx="12" cy="12" r="7.8"/>',
          fill: TEAL,
          details: '<ellipse cx="12" cy="12" rx="3.6" ry="7.7" fill="none" stroke="' + WHITE + '" stroke-width="1.25"/>' + sLine(4.4, 12, 19.6, 12, WHITE, 1.25)
        },
        { el: '<path d="M13.4 12.6 L19.8 15.6 L17 16.8 L15.8 19.6 Z"/>', fill: ORANGE }
      ];
    },
    storageDisk: function () {
      return [
        { el: '<rect x="4.4" y="4.4" width="15.2" height="4.4" rx="1.8"/>', fill: ORANGE, details: sCircle(16.8, 6.6, 0.9, WHITE) },
        { el: '<rect x="4.4" y="9.8" width="15.2" height="4.4" rx="1.8"/>', fill: TEAL, details: sCircle(16.8, 12, 0.9, WHITE) },
        { el: '<rect x="4.4" y="15.2" width="15.2" height="4.4" rx="1.8"/>', fill: CREAM, details: sCircle(16.8, 17.4, 0.9, NAVY) }
      ];
    },
    inviteFriends: function () {
      return [
        { el: '<path d="M4.2 19.2 C4.8 15.2 7.2 14.2 10 14.2 C12.8 14.2 15.2 15.2 15.8 19.2 Z"/>', fill: ORANGE },
        { el: '<circle cx="10" cy="8.8" r="3.4"/>', fill: SKIN },
        {
          el: '<circle cx="17.4" cy="11.4" r="3.3"/>',
          fill: TEAL,
          details: sLine(17.4, 9.8, 17.4, 13, WHITE, 1.45) + sLine(15.8, 11.4, 19, 11.4, WHITE, 1.45)
        }
      ];
    },
    phoneContact: function () {
      return [
        {
          el: '<rect x="6.6" y="3.6" width="10.8" height="16.8" rx="2.5"/>',
          fill: TEAL,
          details: sRect(8, 6.2, 8, 10.4, 1.2, ORANGE) + sCircle(12, 18.4, 0.85, WHITE)
        }
      ];
    },
    emailContact: function () {
      return [
        {
          el: '<rect x="3.8" y="5.8" width="16.4" height="12.4" rx="2.4"/>',
          fill: ORANGE,
          details: sPath('M4.4 6.4 L12 12.6 L19.6 6.4 Z', CREAM) + sPath('M4.4 6.6 L12 12.6 L19.6 6.6', 'none', NAVY, 1.3)
        }
      ];
    },
    motorcycle: function () {
      return [
        { el: '<rect x="4.2" y="8.2" width="5.6" height="4.8" rx="1.4"/>', fill: ORANGE },
        {
          el: '<path d="M8.8 12.4 L14.4 12.4 L16.6 16 L6.6 16 Z"/>',
          fill: TEAL,
          details: sPath('M14.8 6.6 L16.8 6.6 L18 15.8', 'none', NAVY, 1.45)
        },
        { el: '<circle cx="6.8" cy="16.8" r="2.5"/>', fill: WHITE, details: sCircle(6.8, 16.8, 1.0, NAVY) },
        { el: '<circle cx="17.8" cy="16.8" r="2.5"/>', fill: WHITE, details: sCircle(17.8, 16.8, 1.0, NAVY) }
      ];
    },
    settingsGear: function () {
      var pts = [];
      for (var i = 0; i < 32; i++) {
        var a = (i * Math.PI * 2) / 32;
        var mod = i % 4;
        var r = (mod === 0 || mod === 1) ? 8.2 : 6.0;
        pts.push((i === 0 ? 'M' : 'L') + (12 + r * Math.cos(a)).toFixed(2) + ' ' + (12 + r * Math.sin(a)).toFixed(2));
      }
      pts.push('Z');
      return [{ el: '<path d="' + pts.join(' ') + '"/>', fill: TEAL, details: sCircle(12, 12, 2.9, ORANGE, NAVY, 1.25) }];
    },
    infoBadge: function () {
      return [
        {
          el: '<circle cx="12" cy="12" r="7.8"/>',
          fill: ORANGE,
          details: sCircle(12, 8.4, 1.05, WHITE) + sLine(12, 11.4, 12, 16, WHITE, 1.75)
        }
      ];
    },
    trackPackage: function () {
      return [
        {
          el: '<rect x="4" y="5.4" width="13.6" height="12" rx="2.4"/>',
          fill: ORANGE,
          details: sPath('M9.4 5.4 L9.4 9.8 L10.8 8.6 L12.2 9.8 L12.2 5.4 Z', CREAM, NAVY, 1.15)
        },
        { el: '<path d="M16.6 16 L20 19.4 L18.8 20.6 L15.4 17.2 Z"/>', fill: TEAL },
        { el: '<circle cx="14.6" cy="14" r="4.1"/>', fill: TEAL, details: sCircle(14.6, 14, 2.3, WHITE, NAVY, 1.1) }
      ];
    },
    calculateRate: function () {
      var dots = '';
      [11.6, 14.4, 17].forEach(function (ry) {
        [8, 11.2, 14.2].forEach(function (rx) {
          dots += sCircle(rx, ry, 0.9, WHITE);
        });
      });
      return [
        {
          el: '<rect x="5.2" y="4" width="12" height="15.6" rx="2.6"/>',
          fill: ORANGE,
          details: sRect(7.2, 5.8, 8, 3.6, 1, TEAL, NAVY, 1.1) + dots
        },
        {
          el: '<circle cx="17.2" cy="16.4" r="3.7"/>',
          fill: TEAL,
          details: sPath('M16.1 17.3 L18.1 15.3 M16.6 15.3 L18.1 15.3 L18.1 16.8', 'none', WHITE, 1.3)
        }
      ];
    },
    supportAgent: function () {
      return [
        {
          el: '<path d="M4 19.8 C4.6 15.2 7.6 14.2 10.6 14.2 C13.6 14.2 16.6 15.2 17.2 19.8 Z"/>',
          fill: ORANGE,
          details: sPath('M8.4 14.4 L10.6 16.6 L12.8 14.4', 'none', NAVY, 1.15)
        },
        {
          el: '<circle cx="10.6" cy="9.4" r="3.6"/>',
          fill: SKIN,
          details:
            sPath('M7.1 9.2 C7.2 5.6 14 5.6 14.1 9 C12.4 7.8 9 7.8 7.1 9.2 Z', NAVY) +
            sCircle(9.4, 9.8, 0.48, NAVY) + sCircle(11.8, 9.8, 0.48, NAVY) +
            sPath('M9.3 11 Q10.6 12 11.9 11', 'none', NAVY, 1.0) +
            sPath('M6.3 9 A4.3 4.3 0 0 1 14.9 9', 'none', TEAL, 1.45)
        },
        { el: '<rect x="5.8" y="8.4" width="1.8" height="3" rx="0.9"/>', fill: TEAL },
        { el: '<rect x="13.6" y="8.4" width="1.8" height="3" rx="0.9"/>', fill: TEAL },
        {
          el: '<rect x="14.8" y="4" width="5.8" height="5.6" rx="1.6"/>',
          fill: WHITE,
          details: sPath('M16.7 6 C16.7 5 18.7 5 18.7 6.2 C18.7 6.9 17.7 7 17.7 7.6', 'none', NAVY, 1.15) + sCircle(17.7, 8.6, 0.55, NAVY)
        }
      ];
    }
  };

  var LINES = {
    eyeVisible: function (ink) {
      return '<path d="M3 12 C6.2 6.4 17.8 6.4 21 12 C17.8 17.6 6.2 17.6 3 12 Z"/><circle cx="12" cy="12" r="2.5"/><circle cx="12" cy="12" r="1" fill="' + ink + '" stroke="none"/>';
    },
    eyeHidden: function (ink) {
      return '<path d="M3 12 C6.2 6.4 17.8 6.4 21 12 C17.8 17.6 6.2 17.6 3 12 Z"/><circle cx="12" cy="12" r="2.5"/><circle cx="12" cy="12" r="1" fill="' + ink + '" stroke="none"/><line x1="4.4" y1="4.4" x2="19.6" y2="19.6"/>';
    },
    chevronRight: function () {
      return '<path d="M9.2 6.4 L14.8 12 L9.2 17.6"/>';
    },
    refresh: function () {
      return '<path d="M18.63 9.2 A7.2 7.2 0 1 1 10.48 4.96"/><path d="M15.2 4.8 L18.6 6.4 L17.2 9.8"/>';
    },
    errorCircle: function (ink) {
      return '<circle cx="12" cy="12" r="8.2"/><line x1="12" y1="7.8" x2="12" y2="13"/><circle cx="12" cy="16" r="1" fill="' + ink + '" stroke="none"/>';
    },
    logout: function () {
      return '<path d="M10.8 4.8 L6.4 4.8 Q4.6 4.8 4.6 6.6 L4.6 17.4 Q4.6 19.2 6.4 19.2 L10.8 19.2"/><line x1="9.8" y1="12" x2="19.2" y2="12"/><path d="M15.8 8.6 L19.4 12 L15.8 15.4"/>';
    },
    personalAccount: function () {
      return '<circle cx="12" cy="8.2" r="3.3"/><path d="M5.4 19.2 C6 15.2 8.8 14.2 12 14.2 C15.2 14.2 18 15.2 18.6 19.2"/>';
    },
    courierAccount: function () {
      return '<rect x="4.2" y="8" width="15.6" height="10.8" rx="2.4"/><path d="M8.8 8 L8.8 5.8 Q8.8 4.8 9.8 4.8 L14.2 4.8 Q15.2 4.8 15.2 5.8 L15.2 8"/><line x1="4.2" y1="12.4" x2="19.8" y2="12.4"/>';
    }
  };

  function renderIcon(kind, size, color) {
    var sz = size || 28;
    if (LINES[kind]) {
      var ink = color || '#1B3139';
      return renderLineSvg(LINES[kind](ink), sz, ink);
    }
    if (STICKERS[kind]) {
      return renderStickerSvg(STICKERS[kind](), sz);
    }
    return '';
  }

  /* WalletHeroIllustration from wallet_ui_components.dart (84x68 3D orange wallet + gold coins) */
  function renderWalletHeroIllustration() {
    return (
      '<svg viewBox="0 0 84 68" width="84" height="68" aria-hidden="true" style="display:block;flex-shrink:0;">' +
        '<defs>' +
          '<linearGradient id="ccWalletGrad" x1="0%" y1="0%" x2="100%" y2="100%">' +
            '<stop offset="0%" stop-color="#FFC59F"/>' +
            '<stop offset="52%" stop-color="#FF9F68"/>' +
            '<stop offset="100%" stop-color="#F97E41"/>' +
          '</linearGradient>' +
          '<linearGradient id="ccCoinGrad" x1="0%" y1="0%" x2="100%" y2="100%">' +
            '<stop offset="0%" stop-color="#FFE066"/>' +
            '<stop offset="100%" stop-color="#F59F00"/>' +
          '</linearGradient>' +
        '</defs>' +
        '<ellipse cx="52" cy="11" rx="14" ry="11" fill="url(#ccCoinGrad)"/>' +
        '<g transform="rotate(-3.5 42 36)">' +
          '<rect x="10" y="13" width="60" height="44" rx="12" fill="url(#ccWalletGrad)"/>' +
          '<circle cx="29" cy="35" r="7" fill="none" stroke="rgba(255,255,255,0.45)" stroke-width="2"/>' +
          '<text x="29" y="39" text-anchor="middle" fill="rgba(255,255,255,0.85)" font-size="10" font-weight="800" font-family="Roboto,sans-serif">C</text>' +
          '<rect x="52" y="25" width="22" height="19" rx="9.5" fill="rgba(255,255,255,0.28)"/>' +
          '<circle cx="62" cy="34.5" r="3.8" fill="#FFE066"/>' +
        '</g>' +
        '<circle cx="69" cy="54" r="9.5" fill="url(#ccCoinGrad)" stroke="rgba(255,255,255,0.45)" stroke-width="1.2"/>' +
      '</svg>'
    );
  }

  var BRAND_ASSETS = {
    QRIS: { file: 'qris.png', bg: '#FFFFFF', fg: '#E11D48', label: 'QRIS' },
    BNI: { file: 'bni.png', bg: '#F15A23', fg: '#FFFFFF', label: 'BNI' },
    BRI: { file: 'bri.png', bg: '#00529C', fg: '#FFFFFF', label: 'BRI' },
    BCA: { file: 'bca.png', bg: '#0060AF', fg: '#FFFFFF', label: 'BCA' },
    MANDIRI: { file: 'mandiri.png', bg: '#1A3668', fg: '#FFFFFF', label: 'Mandiri' },
    PERMATA: { file: 'permata.png', bg: '#009A44', fg: '#FFFFFF', label: 'Permata' },
    CIMB: { file: 'cimb.png', bg: '#B01B2E', fg: '#FFFFFF', label: 'CIMB' },
    BSI: { file: 'bsi.png', bg: '#00A39D', fg: '#FFFFFF', label: 'BSI' },
    BTN: { file: 'btn.png', bg: '#005E9E', fg: '#FFFFFF', label: 'BTN' },
    DANAMON: { file: 'danamon.png', bg: '#FFB700', fg: '#0F172A', label: 'Danamon' },
    DANA: { file: 'dana.png', bg: '#118EEA', fg: '#FFFFFF', label: 'DANA' },
    OVO: { file: 'ovo.png', bg: '#4C3494', fg: '#FFFFFF', label: 'OVO' },
    GOPAY: { file: 'gopay.png', bg: '#00AED6', fg: '#FFFFFF', label: 'GoPay' },
    SHOPEEPAY: { file: 'shopeepay.png', bg: '#EE4D2D', fg: '#FFFFFF', label: 'SPay' },
    SHOPEE: { file: 'shopeepay.png', bg: '#EE4D2D', fg: '#FFFFFF', label: 'SPay' },
    SPAY: { file: 'shopeepay.png', bg: '#EE4D2D', fg: '#FFFFFF', label: 'SPay' },
    LINKAJA: { file: 'linkaja.png', bg: '#E82529', fg: '#FFFFFF', label: 'LinkAja' },
    ALFAMART: { file: 'alfamart.png', bg: '#DC2626', fg: '#FFFFFF', label: 'Alfamart' },
    INDOMARET: { file: 'indomaret.png', bg: '#DC2626', fg: '#FFFFFF', label: 'Indomaret' }
  };

  function resolveBrand(code) {
    var up = String(code || '').toUpperCase();
    var keys = ['QRIS', 'DANAMON', 'SHOPEEPAY', 'SHOPEE', 'SPAY', 'MANDIRI', 'PERMATA', 'LINKAJA', 'ALFAMART', 'INDOMARET', 'GOPAY', 'CIMB', 'DANA', 'BCA', 'BRI', 'BNI', 'BSI', 'BTN', 'OVO'];
    for (var i = 0; i < keys.length; i++) {
      if (up.indexOf(keys[i]) !== -1) return BRAND_ASSETS[keys[i]];
    }
    return { file: null, bg: '#0F4C9C', fg: '#FFFFFF', label: up.slice(0, 3) || '?' };
  }

  function renderPaymentLogo(code, opts) {
    var o = opts || {};
    var h = o.size || 40;
    var w = o.width || h;
    var r = o.borderRadius !== undefined ? o.borderRadius : 8;
    var assetBase = (!o.assetBase || o.assetBase === '../../assets' || o.assetBase === '../../assets/') ? '../../assets/images/payment/' : o.assetBase;
    var brand = resolveBrand(code);
    var inner = brand.file
      ? '<img src="' + assetBase + brand.file + '" alt="' + brand.label + '" style="width:100%;height:100%;object-fit:contain;" onerror="this.style.display=\'none\';this.nextElementSibling.style.display=\'flex\';" />' +
        '<span style="display:none;width:100%;height:100%;align-items:center;justify-content:center;border-radius:' + (r * 0.6) + 'px;background:' + brand.bg + ';color:' + brand.fg + ';font-size:' + Math.round(h * 0.32) + 'px;font-weight:800;">' + brand.label + '</span>'
      : '<span style="display:flex;width:100%;height:100%;align-items:center;justify-content:center;border-radius:' + (r * 0.6) + 'px;background:' + brand.bg + ';color:' + brand.fg + ';font-size:' + Math.round(h * 0.32) + 'px;font-weight:800;">' + brand.label + '</span>';

    return '<div style="width:' + w + 'px;height:' + h + 'px;background:#FFFFFF;border-radius:' + r + 'px;border:1px solid #E2E8F0;padding:' + Math.round(h * 0.12) + 'px;display:inline-flex;align-items:center;justify-content:center;flex-shrink:0;">' + inner + '</div>';
  }

  function hydrateIcons(root) {
    var els = (root || document).querySelectorAll('[data-cc-icon]');
    for (var i = 0; i < els.length; i++) {
      var el = els[i];
      var kind = el.getAttribute('data-cc-icon');
      var sz = Number(el.getAttribute('data-cc-size') || 28);
      var col = el.getAttribute('data-cc-color') || null;
      el.innerHTML = renderIcon(kind, sz, col);
    }
  }

  global.CCIcons = {
    render: renderIcon,
    hydrate: hydrateIcons,
    walletHero: renderWalletHeroIllustration,
    paymentLogo: renderPaymentLogo
  };
})(window);
