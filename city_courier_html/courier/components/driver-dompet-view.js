(function (global) {
  function ensureDompetStyles() {
    if (document.getElementById('cc-driver-dompet-styles')) return;
    var style = document.createElement('style');
    style.id = 'cc-driver-dompet-styles';
    style.textContent = [
      '.dompet-hero-wrap { position: relative; overflow: hidden; }',
      '.dompet-hero-fg { position: relative; z-index: 1; }',
      '.dompet-header-row { height: 54px; padding: 0 6px; display: flex; align-items: center; }',
      '.dompet-header-btn { position: relative; width: 48px; height: 48px; border-radius: 50%; border: none; background: transparent; color: #FFFFFF; display: inline-flex; align-items: center; justify-content: center; cursor: pointer; flex-shrink: 0; }',
      '.dompet-header-btn:hover { background: rgba(255, 255, 255, 0.14); }',
      '.dompet-header-title { flex: 1; text-align: center; font-size: 17px; font-weight: 700; color: #FFFFFF; }',
      '.dompet-notif-dot { position: absolute; right: 12px; top: 12px; width: 8px; height: 8px; border-radius: 50%; background: #FFFFFF; border: 1.5px solid #FA5A00; }',
      '.dompet-frozen-banner { padding: 14px; margin-bottom: 12px; background: #FEF2F2; border-radius: 14px; border: 1px solid #FECACA; display: flex; align-items: center; gap: 10px; }',
      '.dompet-history-card { background: #FFFFFF; border-radius: 18px; padding: 16px 16px 8px; box-shadow: 0 4px 14px rgba(0, 0, 0, 0.04); }',
      '.dompet-tx-tile { display: flex; align-items: center; gap: 12px; padding: 10px 2px; border-radius: 12px; cursor: pointer; }',
      '.dompet-tx-tile:hover { background: #F8FAFC; }',
      '.dompet-tx-icon { width: 40px; height: 40px; border-radius: 12px; display: flex; align-items: center; justify-content: center; flex-shrink: 0; }'
    ].join('\n');
    document.head.appendChild(style);
  }

  function mount(options) {
    ensureDompetStyles();
    var opts = options || {};
    var root = document.getElementById(opts.rootId || 'appRoot');
    if (!root) return;

    var hideBal = false;
    var viewState = global.CCState.getQueryParam('state') || opts.defaultState || 'normal';
    var showBack = opts.canPop === true || global.CCState.getQueryParam('canPop') === '1';

    var NOTIFS = [
      {
        level: 'success',
        title: 'Komisi Masuk +Rp 18.500',
        message: 'Pendapatan pengantaran order #CC-20260409-0021 telah dikreditkan ke saldo tersedia.',
        time: '10 menit lalu'
      },
      {
        level: 'info',
        title: 'Auto-Payout Eligible',
        message: 'Saldo tersedia Anda memenuhi batas minimum pencairan otomatis harian.',
        time: '2 jam lalu'
      },
      {
        level: 'success',
        title: 'Penarikan Dana Berhasil',
        message: 'Penarikan Rp 300.000 ke rekening BCA ••890 telah selesai diproses.',
        time: '1 hari lalu'
      }
    ];

    var RECENT_TXS = [
      {
        id: 'CTX-1',
        title: 'Pendapatan Order #CC-20260409-0021',
        date: '09 Apr 2026, 14:35',
        amount: 18500,
        isCredit: true,
        status: 'success',
        statusLabel: 'Berhasil'
      },
      {
        id: 'CTX-2',
        title: 'Penarikan ke BCA ••890',
        date: '08 Apr 2026, 18:10',
        amount: 300000,
        isCredit: false,
        status: 'success',
        statusLabel: 'Berhasil'
      },
      {
        id: 'CTX-3',
        title: 'Pendapatan Order #CC-20260408-0018',
        date: '08 Apr 2026, 13:20',
        amount: 22000,
        isCredit: true,
        status: 'success',
        statusLabel: 'Berhasil'
      },
      {
        id: 'CTX-4',
        title: 'Penarikan ke DANA ••1234',
        date: '07 Apr 2026, 19:05',
        amount: 150000,
        isCredit: false,
        status: 'processing',
        statusLabel: 'Diproses'
      },
      {
        id: 'CTX-5',
        title: 'Pendapatan Order #CC-20260407-0014',
        date: '07 Apr 2026, 11:45',
        amount: 15000,
        isCredit: true,
        status: 'success',
        statusLabel: 'Berhasil'
      }
    ];

    function openNotifSheet() {
      var html =
        '<div>' +
          '<div style="display:flex;align-items:center;justify-content:space-between;padding-bottom:8px;border-bottom:1px solid #F1F5F9;">' +
            '<span style="font-size:16px;font-weight:600;color:#191B23;">Notifikasi</span>' +
            '<button type="button" id="btnReloadNotif" style="width:36px;height:36px;border-radius:50%;border:none;background:transparent;color:#64748B;display:flex;align-items:center;justify-content:center;cursor:pointer;" title="Muat ulang">' +
              '<span class="material-icons-round" style="font-size:20px;">refresh</span>' +
            '</button>' +
          '</div>' +
          '<div style="padding-top:4px;">' +
            NOTIFS.map(function (n, idx) {
              var col = n.level === 'success' ? '#16A34A' : (n.level === 'error' ? '#DC2626' : '#2563EB');
              var bg = n.level === 'success' ? 'rgba(22,163,74,0.1)' : (n.level === 'error' ? 'rgba(220,38,38,0.1)' : 'rgba(37,99,235,0.1)');
              var ico = n.level === 'success' ? 'check_circle_outline' : (n.level === 'error' ? 'error_outline' : 'notifications_none');
              return (
                '<div style="padding:12px 0;' + (idx < NOTIFS.length - 1 ? 'border-bottom:1px solid #F1F5F9;' : '') + 'display:flex;align-items:flex-start;gap:12px;">' +
                  '<div style="width:34px;height:34px;border-radius:50%;background:' + bg + ';color:' + col + ';display:flex;align-items:center;justify-content:center;flex-shrink:0;">' +
                    '<span class="material-icons-round" style="font-size:18px;">' + ico + '</span>' +
                  '</div>' +
                  '<div style="flex:1;min-width:0;">' +
                    '<div style="font-size:13.5px;font-weight:600;color:#191B23;">' + n.title + '</div>' +
                    '<div style="font-size:12.5px;line-height:1.4;color:#64748B;margin-top:2px;">' + n.message + '</div>' +
                    '<div style="font-size:11px;color:#94A3B8;margin-top:4px;">' + n.time + '</div>' +
                  '</div>' +
                '</div>'
              );
            }).join('') +
          '</div>' +
        '</div>';
      var sheet = global.CCSheet.open({ content: html });
      var reloadBtn = sheet.body.querySelector('#btnReloadNotif');
      if (reloadBtn) {
        reloadBtn.addEventListener('click', function () {
          global.CCToast.show('[Demo UI] Notifikasi dompet diperbarui.', 'dark');
        });
      }
    }

    function headerLeftHtml() {
      if (!showBack) {
        return '<div style="width:48px;flex-shrink:0;"></div>';
      }
      return (
        '<button type="button" id="btnBack" class="dompet-header-btn" aria-label="Kembali">' +
          '<span class="material-icons-round" style="font-size:22px;">arrow_back</span>' +
        '</button>'
      );
    }

    function renderStandaloneHeader() {
      return (
        '<div class="dompet-hero-wrap" style="height:66px;flex-shrink:0;">' +
          global.CCWalletUI.renderOrangeHeroBackground(66) +
          '<div class="dompet-hero-fg" style="padding-top:10px;">' +
            '<div class="dompet-header-row">' +
              headerLeftHtml() +
              '<div class="dompet-header-title">Dompet Saya</div>' +
              '<button type="button" id="btnNotif" class="dompet-header-btn" aria-label="Notifikasi">' +
                '<span class="material-icons-round" style="font-size:23px;">notifications_none</span>' +
                '<span class="dompet-notif-dot"></span>' +
              '</button>' +
            '</div>' +
          '</div>' +
        '</div>'
      );
    }

    function renderCompactTile(tx) {
      var isIn = !!tx.isCredit;
      var bg = isIn ? '#ECFDF5' : 'rgba(236, 91, 19, 0.1)';
      var fg = isIn ? '#15803D' : '#EC5B13';
      var iconName = isIn ? 'save_alt' : 'north_east';
      var sign = isIn ? '+' : '-';
      var amtColor = isIn ? '#16A34A' : '#0F172A';
      var statusHtml = tx.status !== 'success'
        ? '<span style="font-size:11px;font-weight:600;color:' + (tx.status === 'processing' ? '#D97706' : '#DC2626') + ';"> • ' + tx.statusLabel + '</span>'
        : '';

      return (
        '<div class="dompet-tx-tile" data-tx-id="' + tx.id + '">' +
          '<div class="dompet-tx-icon" style="background:' + bg + ';color:' + fg + ';">' +
            '<span class="material-icons-round" style="font-size:20px;">' + iconName + '</span>' +
          '</div>' +
          '<div style="flex:1;min-width:0;">' +
            '<div style="font-size:13.5px;font-weight:600;color:#0F172A;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + tx.title + '</div>' +
            '<div style="font-size:11.5px;color:#64748B;margin-top:3px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">' + tx.date + statusHtml + '</div>' +
          '</div>' +
          '<div style="font-size:13.5px;font-weight:700;color:' + amtColor + ';white-space:nowrap;">' + sign + global.CCFormat.formatRupiah(tx.amount) + '</div>' +
        '</div>'
      );
    }

    function bindHeaderCommon() {
      var backBtn = document.getElementById('btnBack');
      if (backBtn) backBtn.addEventListener('click', function () { global.CCNav.back(); });
      var notifBtn = document.getElementById('btnNotif');
      if (notifBtn) notifBtn.addEventListener('click', openNotifSheet);
    }

    function render() {
      var st = global.CCState.load();
      var cs = st.courier || {};
      var cw = st.courierWallet || {};
      var available = cs.walletAvailable !== undefined ? cs.walletAvailable : (cw.available !== undefined ? cw.available : 1240000);
      var pending = cs.walletPending !== undefined ? cs.walletPending : (cw.pending !== undefined ? cw.pending : 215000);
      var reserved = cw.reserved !== undefined ? cw.reserved : 0;
      var held = pending + reserved;
      var total = available + pending;

      var isFrozen = viewState === 'frozen';
      var isEmpty = viewState === 'empty';
      var isError = viewState === 'error';
      var isBiometric = viewState === 'biometric';

      if (isBiometric) {
        root.innerHTML =
          '<div style="flex:1;background:#F9FAFB;display:flex;flex-direction:column;">' +
            renderStandaloneHeader() +
            '<div class="cc-state-center" style="padding:24px;">' +
              '<div style="width:68px;height:68px;border-radius:20px;background:rgba(236,91,19,0.1);display:flex;align-items:center;justify-content:center;color:#EC5B13;">' +
                '<span class="material-icons-round" style="font-size:36px;">fingerprint</span>' +
              '</div>' +
              '<div style="font-size:18px;font-weight:700;color:#0F172A;">Dompet Terkunci</div>' +
              '<div style="font-size:13px;color:#64748B;max-width:260px;line-height:1.45;">Verifikasi biometrik diperlukan untuk melindungi saldo Anda.</div>' +
              '<button type="button" id="btnUnlock" class="cc-btn cc-btn--primary" style="width:240px;margin-top:8px;">' +
                '<span class="material-icons-round" style="font-size:20px;">fingerprint</span>' +
                '<span>Buka dengan Biometrik</span>' +
              '</button>' +
            '</div>' +
          '</div>' +
          global.CCDriverNav.render(2);
        global.CCDriverNav.bind(root, 2);
        bindHeaderCommon();
        document.getElementById('btnUnlock').addEventListener('click', function () {
          viewState = 'normal';
          render();
        });
        return;
      }

      if (isError) {
        root.innerHTML =
          '<div style="flex:1;background:#F9FAFB;display:flex;flex-direction:column;">' +
            renderStandaloneHeader() +
            '<div class="cc-state-center" style="padding:24px;">' +
              '<div style="width:64px;height:64px;border-radius:50%;background:#FEF2F2;color:#DC2626;display:flex;align-items:center;justify-content:center;">' +
                '<span class="material-icons-round" style="font-size:34px;">cloud_off</span>' +
              '</div>' +
              '<div style="font-size:16px;font-weight:700;color:#0F172A;">Gagal memuat data dompet</div>' +
              '<div style="font-size:13px;color:#64748B;max-width:260px;line-height:1.45;">Periksa koneksi internet Anda lalu muat ulang saldo dompet kurir.</div>' +
              '<button type="button" id="btnRetry" class="cc-btn cc-btn--primary" style="width:180px;margin-top:6px;">' +
                '<span class="material-icons-round" style="font-size:18px;">refresh</span>' +
                '<span>Coba Lagi</span>' +
              '</button>' +
            '</div>' +
          '</div>' +
          global.CCDriverNav.render(2);
        global.CCDriverNav.bind(root, 2);
        bindHeaderCommon();
        document.getElementById('btnRetry').addEventListener('click', function () {
          viewState = 'normal';
          render();
        });
        return;
      }

      var txsToRender = isEmpty ? [] : RECENT_TXS;

      root.innerHTML =
        '<div class="cc-scroll" style="background:#F9FAFB;">' +
          '<div class="dompet-hero-wrap">' +
            global.CCWalletUI.renderOrangeHeroBackground(218) +
            '<div class="dompet-hero-fg">' +
              '<div style="padding-top:10px;">' +
                '<div class="dompet-header-row">' +
                  headerLeftHtml() +
                  '<div class="dompet-header-title">Dompet Saya</div>' +
                  '<button type="button" id="btnNotif" class="dompet-header-btn" aria-label="Notifikasi">' +
                    '<span class="material-icons-round" style="font-size:23px;">notifications_none</span>' +
                    '<span class="dompet-notif-dot"></span>' +
                  '</button>' +
                '</div>' +
              '</div>' +
              '<div style="height:8px;"></div>' +
              '<div style="padding:0 16px;">' +
                (isFrozen
                  ? '<div class="dompet-frozen-banner">' +
                      '<span class="material-icons-round" style="font-size:18px;color:#DC2626;flex-shrink:0;">ac_unit</span>' +
                      '<div style="font-size:12px;font-weight:600;color:#991B1B;line-height:1.35;">Dompet Dibekukan: Hubungi Admin City Courier</div>' +
                    '</div>'
                  : '') +
                global.CCWalletUI.renderFloatingBalanceCard({
                  hideBalance: hideBal,
                  balanceLabel: 'Saldo Tersedia',
                  available: available,
                  stat1Label: 'Dana tertahan',
                  stat1Value: held,
                  stat2Label: 'Total saldo',
                  stat2Value: total,
                  stat2IsCount: false,
                  ctaLabel: 'Tarik Saldo',
                  ctaIcon: 'save_alt',
                  ctaDisabled: isFrozen
                }) +
              '</div>' +
            '</div>' +
          '</div>' +

          '<div style="height:14px;"></div>' +
          '<div style="padding:0 16px 96px;">' +
            '<div class="dompet-history-card">' +
              '<div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:6px;">' +
                '<div style="font-size:16px;font-weight:700;color:#0F172A;">Riwayat Transaksi</div>' +
                '<a href="courier-riwayat-transaksi.html" style="display:inline-flex;align-items:center;gap:2px;padding:4px;border-radius:8px;font-size:13px;font-weight:700;color:#EC5B13;text-decoration:none;">' +
                  '<span>Lihat Semua</span>' +
                  '<span class="material-icons-round" style="font-size:17px;">chevron_right</span>' +
                '</a>' +
              '</div>' +
              (txsToRender.length === 0
                ? '<div style="padding:24px 8px;text-align:center;">' +
                    '<span class="material-icons-round" style="font-size:36px;color:#94A3B8;">receipt_long</span>' +
                    '<div style="font-size:13.5px;font-weight:700;color:#64748B;margin-top:8px;">Belum ada transaksi dompet</div>' +
                    '<div style="font-size:12px;color:#94A3B8;margin-top:4px;line-height:1.45;">Pendapatan pengantaran dan penarikan saldo Anda akan tercatat di sini.</div>' +
                  '</div>'
                : txsToRender.map(renderCompactTile).join('')) +
            '</div>' +
          '</div>' +
        '</div>' +
        global.CCDriverNav.render(2);

      global.CCDriverNav.bind(root, 2);
      bindHeaderCommon();

      var eye = root.querySelector('[data-wallet-eye]');
      if (eye) eye.addEventListener('click', function () { hideBal = !hideBal; render(); });
      var cta = root.querySelector('[data-wallet-primary]');
      if (cta) {
        cta.addEventListener('click', function () {
          if (!isFrozen) global.CCNav.go('courier-withdrawal-v1.html');
        });
      }
      root.querySelectorAll('[data-tx-id]').forEach(function (el) {
        el.addEventListener('click', function () {
          var txId = el.getAttribute('data-tx-id');
          var stateParam = (txId === 'CTX-2' || txId === 'CTX-4') ? '&state=payout' : '';
          global.CCNav.go('courier-transaction-detail.html?id=' + encodeURIComponent(txId) + stateParam);
        });
      });
    }

    render();

    global.CCShell.init({
      role: 'Courier',
      screenName: opts.screenName || 'DompetScreen',
      currentState: viewState,
      states: [
        { id: 'normal', label: 'Normal (Saldo Aktif)' },
        { id: 'frozen', label: 'Dompet Dibekukan' },
        { id: 'empty', label: 'Riwayat Kosong' },
        { id: 'biometric', label: 'Biometric Lock' },
        { id: 'error', label: 'Error State' }
      ],
      onStateChange: function (next) { viewState = next; render(); },
      links: [
        { label: 'Riwayat Pendapatan', href: 'courier-riwayat-transaksi.html' },
        { label: 'Tarik Saldo V1', href: 'courier-withdrawal-v1.html' },
        { label: 'Laporan Pendapatan', href: 'courier-earnings-overview.html' },
        { label: 'Riwayat Payout', href: 'courier-payout-history.html' }
      ]
    });
  }

  global.CCDriverDompetView = {
    mount: mount
  };
})(window);
