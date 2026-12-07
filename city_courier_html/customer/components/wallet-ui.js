/* City Courier — Shared Wallet UI Components (wallet_ui_components.dart & wallet_history_tile.dart) */
(function (global) {
  'use strict';

  function renderOrangeHeroBackground(heightPx) {
    var h = heightPx || 214;
    return (
      '<div style="position:absolute;top:0;left:0;right:0;z-index:0;height:' + h + 'px;background:linear-gradient(135deg,#EB5908 0%,#FA5A00 50%,#FF7A22 100%);overflow:hidden;pointer-events:none;">' +
        '<div style="position:absolute;top:-36px;right:-28px;width:170px;height:170px;border-radius:50%;background:rgba(255,255,255,0.08);"></div>' +
        '<div style="position:absolute;top:28px;right:20px;width:110px;height:110px;border-radius:50%;background:rgba(255,255,255,0.06);"></div>' +
      '</div>'
    );
  }

  function renderFloatingBalanceCard(opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var hidden = !!o.hideBalance;
    var fmt = function (v) { return hidden ? 'Rp ••••••' : F.formatRupiah(v || 0); };
    var stat2Text = o.stat2IsCount ? (hidden ? '••' : String(o.stat2Value || 0)) : fmt(o.stat2Value);
    return (
      '<div style="background:var(--cc-surface);border-radius:20px;padding:18px 20px;box-shadow:0 6px 18px rgba(0,0,0,0.06);">' +
        '<div style="display:flex;align-items:center;justify-content:space-between;">' +
          '<span style="font-size:13px;font-weight:500;color:#64748B;">' + (o.balanceLabel || 'Saldo Tersedia') + '</span>' +
          '<button type="button" data-wallet-eye style="background:none;border:none;color:#0F172A;cursor:pointer;display:flex;padding:4px;" aria-label="Sembunyikan/Tampilkan Saldo">' +
            '<span class="material-icons-round" style="font-size:20px;">' + (hidden ? 'visibility_off' : 'visibility') + '</span>' +
          '</button>' +
        '</div>' +
        '<div style="font-size:28px;font-weight:800;color:var(--cc-ink);margin:4px 0 14px;letter-spacing:-0.6px;">' + fmt(o.available) + '</div>' +
        '<div style="background:#F6F7FA;border-radius:14px;padding:12px 14px;display:grid;grid-template-columns:1fr 1px 1fr;gap:12px;align-items:center;margin-bottom:16px;">' +
          '<div style="display:flex;align-items:center;gap:8px;">' +
            '<span class="material-icons-round" style="font-size:18px;color:#EC5B13;">lock_outline</span>' +
            '<div><div style="font-size:11px;color:#64748B;">' + (o.stat1Label || 'Dana tertahan') + '</div><div style="font-size:13.5px;font-weight:700;color:#0F172A;">' + fmt(o.stat1Value) + '</div></div>' +
          '</div>' +
          '<div style="background:#E2E8F0;height:30px;"></div>' +
          '<div style="display:flex;align-items:center;gap:8px;">' +
            '<span class="material-icons-round" style="font-size:18px;color:#EC5B13;">layers</span>' +
            '<div><div style="font-size:11px;color:#64748B;">' + (o.stat2Label || 'Total masuk') + '</div><div style="font-size:13.5px;font-weight:700;color:#0F172A;">' + stat2Text + '</div></div>' +
          '</div>' +
        '</div>' +
        '<button type="button" data-wallet-primary class="cc-btn cc-btn--primary" style="height:46px;min-height:46px;border-radius:12px;font-size:14.5px;font-weight:700;" ' + (o.ctaDisabled ? 'disabled' : '') + '>' +
          '<span class="material-icons-round" style="font-size:19px;">' + (o.ctaIcon || 'add_circle_outline') + '</span>' +
          '<span>' + (o.ctaLabel || 'Top-Up Saldo') + '</span>' +
        '</button>' +
      '</div>'
    );
  }

  function renderTxTile(tx, opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var isCredit = !!tx.isCredit;
    var bg = isCredit ? '#ECFDF5' : '#FFF4ED';
    var fg = isCredit ? '#15803D' : '#EC5B13';
    var icon = isCredit ? 'south_west' : 'north_east';
    var sign = isCredit ? '+' : '-';
    var wrapStyle = o.cardStyle
      ? 'background:#FFF;border:1px solid #E2E8F0;border-radius:14px;padding:12px 14px;margin-bottom:10px;box-shadow:0 4px 10px rgba(0,0,0,0.03);'
      : 'padding:10px 2px;border-bottom:1px solid #F1F5F9;';

    return (
      '<div data-tx-id="' + (tx.id || '') + '" style="' + wrapStyle + 'display:flex;align-items:center;gap:12px;cursor:pointer;">' +
        '<div style="width:40px;height:40px;border-radius:12px;background:' + bg + ';color:' + fg + ';display:flex;align-items:center;justify-content:center;flex-shrink:0;">' +
          '<span class="material-icons-round" style="font-size:19px;">' + icon + '</span>' +
        '</div>' +
        '<div style="flex:1;min-width:0;">' +
          '<div style="font-size:13px;font-weight:600;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + tx.title + '</div>' +
          '<div style="font-size:11.5px;color:#64748B;margin-top:2px;">' + tx.date + (o.compact ? '' : ' • ' + (tx.statusLabel || 'Berhasil')) + '</div>' +
        '</div>' +
        '<div style="font-size:13.5px;font-weight:800;color:' + (isCredit ? '#16A34A' : '#0F172A') + ';white-space:nowrap;">' + sign + F.formatRupiah(tx.amount) + '</div>' +
      '</div>'
    );
  }

  function renderReceiptPaper(opts) {
    var o = opts || {};
    var F = global.CCFormat;
    var statusColor = o.statusColor || '#16A34A';
    var statusBg = o.statusBg || '#DCFCE7';
    var statusIcon = o.statusIcon || 'check';
    var rowsHtml = (o.rows || []).map(function (r) {
      return '<div style="display:flex;justify-content:space-between;align-items:flex-start;gap:12px;padding:7px 0;font-size:12.5px;">' +
        '<span style="color:#64748B;">' + r.label + '</span>' +
        '<span style="color:#0F172A;font-weight:' + (r.bold ? '700' : '600') + ';text-align:right;max-width:60%;word-break:break-word;">' + r.value + '</span>' +
      '</div>';
    }).join('');

    var toothSvg = '<svg viewBox="0 0 358 8" preserveAspectRatio="none" style="display:block;width:100%;height:7px;">';
    var txPts = [];
    for (var px = 0; px <= 358; px += 16) {
      txPts.push(px + ',0 ' + Math.min(358, px + 8) + ',7');
    }
    txPts.push('358,0');
    toothSvg += '<polygon points="0,0 ' + txPts.join(' ') + '" fill="#FFFFFF"/></svg>';

    return (
      '<div style="position:relative;">' +
        '<div style="position:relative;padding:22px 20px 54px;background:linear-gradient(135deg,#F97A16 0%,#EC5B13 55%,#DB4D05 100%);overflow:hidden;text-align:center;color:#FFFFFF;">' +
          '<div style="position:absolute;top:-50px;right:-40px;width:190px;height:190px;border-radius:50%;background:rgba(255,255,255,0.09);"></div>' +
          '<div style="position:absolute;bottom:-40px;left:-30px;width:140px;height:140px;border-radius:50%;background:rgba(255,255,255,0.06);"></div>' +
          '<div style="position:relative;z-index:2;display:flex;flex-direction:column;align-items:center;">' +
            '<div style="width:88px;height:88px;border-radius:50%;background:rgba(255,255,255,0.18);display:flex;align-items:center;justify-content:center;margin-bottom:12px;">' +
              '<div style="width:62px;height:62px;border-radius:50%;background:#FFFFFF;color:' + statusColor + ';display:flex;align-items:center;justify-content:center;box-shadow:0 4px 12px rgba(0,0,0,0.12);">' +
                '<span class="material-icons-round" style="font-size:36px;">' + statusIcon + '</span>' +
              '</div>' +
            '</div>' +
            '<div style="font-size:23px;font-weight:800;">' + (o.headline || 'Transaksi Berhasil') + '</div>' +
            (o.timestamp ? '<div style="font-size:13px;color:rgba(255,255,255,0.9);margin-top:4px;">' + o.timestamp + '</div>' : '') +
          '</div>' +
        '</div>' +
        '<div style="margin:-26px 16px 16px;position:relative;z-index:3;filter:drop-shadow(0 5px 14px rgba(0,0,0,0.12));">' +
          '<div style="background:#FFFFFF;border-radius:22px 22px 0 0;padding:22px 20px 18px;">' +
            '<div style="text-align:center;">' +
              '<div style="font-size:11px;font-weight:800;letter-spacing:3px;color:#EC5B13;">CITY COURIER</div>' +
              (o.subtitle ? '<div style="font-size:12px;color:#64748B;margin-top:4px;">' + o.subtitle + '</div>' : '') +
              '<div style="border-top:1.5px dashed #E2E8F0;margin:14px 0;"></div>' +
              '<div style="font-size:12px;color:#64748B;">' + (o.amountLabel || 'Nominal Transaksi') + '</div>' +
              '<div style="font-size:32px;font-weight:800;color:#0F172A;margin:6px 0 10px;letter-spacing:-0.6px;">' + (o.isCredit ? '+' : '-') + F.formatRupiah(o.amount) + '</div>' +
              '<span class="cc-chip" style="background:' + statusBg + ';color:' + statusColor + ';padding:5px 12px;font-size:11.5px;">' + (o.statusLabel || 'Transaksi Berhasil') + '</span>' +
            '</div>' +
            '<div style="border-top:1px solid #E2E8F0;margin:18px 0 14px;"></div>' +
            '<div style="font-size:13px;font-weight:700;color:#0F172A;margin-bottom:6px;">Rincian Transaksi</div>' +
            rowsHtml +
            (o.notice ? '<div style="margin-top:14px;padding:12px;border-radius:12px;background:#FFF4EE;border:1px solid #FFE3D3;display:flex;gap:8px;align-items:flex-start;"><span class="material-icons-round" style="font-size:17px;color:#EC5B13;flex-shrink:0;">info_outline</span><div><div style="font-size:12px;font-weight:700;color:#0F172A;margin-bottom:2px;">Informasi</div><div style="font-size:11.5px;color:#475569;line-height:1.45;">' + o.notice + '</div></div></div>' : '') +
            '<div style="border-top:1.5px dashed #E2E8F0;margin:16px 0 10px;"></div>' +
            '<div style="text-align:center;font-size:11.5px;color:#94A3B8;">Terima kasih telah menggunakan layanan City Courier.</div>' +
          '</div>' +
          toothSvg +
        '</div>' +
      '</div>'
    );
  }

  global.CCWalletUI = {
    renderOrangeHeroBackground: renderOrangeHeroBackground,
    renderFloatingBalanceCard: renderFloatingBalanceCard,
    renderTxTile: renderTxTile,
    renderReceiptPaper: renderReceiptPaper
  };
})(window);
