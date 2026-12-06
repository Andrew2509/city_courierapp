import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/wallet/customer_withdrawal_screen.dart';
import 'package:city_courierapp/screens/wallet/topup_amount_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transaction_detail_screen.dart';
import 'package:city_courierapp/screens/wallet/wallet_transactions_screen.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/security/biometric_guard_service.dart';
import 'package:city_courierapp/services/wallet/customer_wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomerWalletDashboardScreen extends StatefulWidget {
  final CustomerWalletService? service;

  const CustomerWalletDashboardScreen({super.key, this.service});

  @override
  State<CustomerWalletDashboardScreen> createState() =>
      _CustomerWalletDashboardScreenState();
}

class _CustomerWalletDashboardScreenState
    extends State<CustomerWalletDashboardScreen> with WidgetsBindingObserver {
  late final CustomerWalletService _service =
      widget.service ?? CustomerWalletService.instance;
  CustomerWalletSummary? _wallet;
  List<WalletTransactionV1> _recentTx = [];
  bool _loading = true;
  bool _isFetching = false;
  int _requestSeq = 0;
  bool _hideBalance = false;
  bool _biometricLocked = false;
  String? _biometricHint;
  String? _error;
  String? _recentTxError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _unlockWithBiometric() async {
    final res = await BiometricGuardService.authenticate(
      reason: 'Verifikasi sidik jari atau wajah untuk membuka City Wallet',
    );
    if (!mounted) return;
    setState(() {
      _biometricLocked = !res.authenticated;
      _biometricHint = res.authenticated ? null : res.message;
    });
  }

  Future<void> _load() async {
    if (_isFetching) return;
    _isFetching = true;
    final int seq = ++_requestSeq;

    if (mounted) {
      setState(() {
        _loading = _wallet == null;
        _error = null;
        _recentTxError = null;
      });
    }

    try {
      CustomerWalletSummary? wallet;
      Object? walletErr;
      ({List<WalletTransactionV1> items, int currentPage, int lastPage})? txPage;
      Object? txErr;

      // Tangkap error masing-masing future sebelum Future.wait selesai agar
      // tidak pernah meninggalkan Unhandled Exception saat kedua request berjalan paralel.
      await Future.wait([
        _service.getWallet().then((w) {
          wallet = w;
        }).catchError((Object e) {
          walletErr = e;
        }),
        _service.getTransactions(page: 1, perPage: 6).then((p) {
          txPage = p;
        }).catchError((Object e) {
          txErr = e;
        }),
      ]);

      if (!mounted || seq != _requestSeq) return;

      if (walletErr != null || wallet == null) {
        setState(() {
          _error = (walletErr ?? 'Gagal memuat data City Wallet.').toString();
          _loading = false;
        });
        return;
      }

      final needsBiometric =
          wallet!.biometricEnabled && !BiometricGuardService.isSessionUnlocked;

      setState(() {
        _wallet = wallet;
        if (txErr != null) {
          _recentTxError = txErr.toString();
        } else {
          _recentTx = txPage?.items ?? [];
          _recentTxError = null;
        }
        _loading = false;
        _biometricLocked = needsBiometric;
      });

      if (needsBiometric) {
        await _unlockWithBiometric();
      }
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    } finally {
      if (seq == _requestSeq) {
        _isFetching = false;
      }
    }
  }

  void _openTransactions() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WalletTransactionsScreen(service: _service),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: CityWalletUi.scaffoldBg(context),
        body: _loading
            ? Column(
                children: [
                  _buildOrangeHeaderStandalone(topInset, canPop),
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: CityWalletUi.primaryColor,
                      ),
                    ),
                  ),
                ],
              )
            : _biometricLocked
            ? Column(
                children: [
                  _buildOrangeHeaderStandalone(topInset, canPop),
                  Expanded(child: _buildBiometricLockState()),
                ],
              )
            : _error != null
            ? Column(
                children: [
                  _buildOrangeHeaderStandalone(topInset, canPop),
                  Expanded(
                    child: WalletErrorState(message: _error!, onRetry: _load),
                  ),
                ],
              )
            : RefreshIndicator(
                color: CityWalletUi.primaryColor,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    Stack(
                      children: [
                        WalletOrangeBannerBackground(height: topInset + 206),
                        Column(
                          children: [
                            SizedBox(height: topInset),
                            _buildHeaderRow(canPop),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Column(
                                children: [
                                  if (_wallet!.isFrozen) _buildFrozenBanner(),
                                  _buildBalanceCard(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildCustomerWithdrawalStrip(),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      child: _buildRecentTransactionsSection(),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildOrangeHeaderStandalone(double topInset, bool canPop) {
    return Stack(
      children: [
        WalletOrangeBannerBackground(height: topInset + 58),
        Column(
          children: [
            SizedBox(height: topInset),
            _buildHeaderRow(canPop),
          ],
        ),
      ],
    );
  }

  Widget _buildHeaderRow(bool canPop) {
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            if (canPop)
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back,
                  color: Colors.white,
                  size: 22,
                ),
                tooltip: 'Kembali',
              )
            else
              const SizedBox(width: 48),
            Expanded(
              child: Text(
                'City Wallet Saya',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            IconButton(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh, color: Colors.white, size: 21),
              tooltip: 'Muat ulang',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricLockState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: CityWalletUi.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.fingerprint_rounded,
                color: CityWalletUi.primaryColor,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'City Wallet Terkunci',
              style: AppTypography.titleMedium.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: CityWalletUi.ink(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _biometricHint ??
                  'Verifikasi biometrik diperlukan untuk melindungi saldo Anda.',
              textAlign: TextAlign.center,
              style: CityWalletUi.bodyStyle(context),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 240,
              child: ElevatedButton.icon(
                onPressed: _unlockWithBiometric,
                style: CityWalletUi.primaryButtonStyle(context: context),
                icon: const Icon(Icons.fingerprint_rounded),
                label: const Text('Buka dengan Biometrik'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrozenBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.ac_unit_rounded,
            color: CityWalletUi.errorRed,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Wallet Dibekukan: ${_wallet!.freezeReason ?? "Hubungi Admin City Courier"}',
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF991B1B),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    final w = _wallet!;
    final canTopup = !w.isFrozen && w.topupProviderEnabled;

    return WalletFloatingBalanceCard(
      availableBalance: w.availableBalance,
      hideBalance: _hideBalance,
      onToggleHideBalance: () => setState(() => _hideBalance = !_hideBalance),
      leftStatIcon: Icons.lock_outline_rounded,
      leftStatLabel: 'Dana tertahan',
      leftStatAmount: w.reservedBalance,
      rightStatIcon: Icons.layers_outlined,
      rightStatLabel: 'Total masuk',
      rightStatAmount: w.totalCredited,
      primaryIcon: Icons.add_circle_outline,
      primaryLabel: w.topupProviderEnabled
          ? 'Top-Up Saldo'
          : 'Top-Up Dinonaktifkan Admin',
      onPrimaryPressed: !canTopup
          ? null
          : () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => TopupAmountScreen(
                    minAmount: w.topupMinIdr,
                    maxAmount: w.topupMaxIdr,
                    currentBalance: w.availableBalance,
                    service: _service,
                  ),
                ),
              );
              if (changed == true) _load();
            },
    );
  }

  Widget _buildCustomerWithdrawalStrip() {
    final w = _wallet!;
    final canWithdraw = w.withdrawalEnabled && !w.isFrozen;
    final summaryText = _hideBalance
        ? 'Total Saldo & Penarikan disembunyikan'
        : 'Total Saldo: ${formatRupiah(w.effectiveTotalBalance)} • Ditarik: ${formatRupiah(w.totalWithdrawn)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: CityWalletUi.cardDecoration(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            summaryText,
            style: CityWalletUi.captionStyle(context).copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: CityWalletUi.secondaryInk(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomerWithdrawalScreen(
                          wallet: w,
                          service: _service,
                        ),
                      ),
                    ).then((_) => _load());
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CityWalletUi.primaryColor,
                    side: BorderSide(
                      color: canWithdraw
                          ? CityWalletUi.primaryColor
                          : CityWalletUi.lineColor(context),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.account_balance_wallet_outlined, size: 17),
                  label: Text(canWithdraw ? 'Tarik Saldo' : 'Riwayat Penarikan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showNotificationsSheet,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CityWalletUi.ink(context),
                    side: BorderSide(color: CityWalletUi.lineColor(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.notifications_none_rounded, size: 17),
                  label: const Text('Notifikasi'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showNotificationsSheet() async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (_, controller) => FutureBuilder<List<CustomerWalletNotificationItem>>(
          future: _service.getNotifications(),
          builder: (context, snapshot) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notifikasi City Wallet',
                    style: CityWalletUi.sectionTitleStyle(context),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? const Center(child: CircularProgressIndicator())
                        : snapshot.hasError
                            ? Center(child: Text('${snapshot.error}'))
                            : (snapshot.data ?? []).isEmpty
                                ? const Center(
                                    child: Text('Belum ada notifikasi.'),
                                  )
                                : ListView.separated(
                                    controller: controller,
                                    itemCount: snapshot.data!.length,
                                    separatorBuilder: (_, _) => const Divider(height: 16),
                                    itemBuilder: (_, i) {
                                      final n = snapshot.data![i];
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          n.title,
                                          style: CityWalletUi.cardTitleStyle(context)
                                              .copyWith(fontSize: 13.5),
                                        ),
                                        subtitle: Text(
                                          n.message,
                                          style: CityWalletUi.bodyStyle(context)
                                              .copyWith(fontSize: 12),
                                        ),
                                      );
                                    },
                                  ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsSection() {
    if (_recentTxError != null && _recentTx.isEmpty) {
      return WalletDashboardHistoryCard(
        onSeeAll: _openTransactions,
        isEmpty: false,
        emptyTitle: 'Belum ada transaksi wallet',
        emptySubtitle:
            'Top-up, pembayaran, dan refund Anda akan tercatat di sini.',
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: CityWalletUi.errorRed,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  _recentTxError!,
                  textAlign: TextAlign.center,
                  style: CityWalletUi.bodyStyle(context),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _load,
                  style: CityWalletUi.secondaryButtonStyle(
                    borderTint: CityWalletUi.primaryColor,
                    fgColor: CityWalletUi.primaryColor,
                    context: context,
                  ).copyWith(
                    minimumSize: const WidgetStatePropertyAll(Size(150, 40)),
                  ),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return WalletDashboardHistoryCard(
      onSeeAll: _openTransactions,
      isEmpty: _recentTx.isEmpty,
      emptyTitle: 'Belum ada transaksi wallet',
      emptySubtitle:
          'Top-up, pembayaran, dan refund Anda akan tercatat di sini.',
      children: _recentTx
          .map(
            (tx) => WalletTxTile(
              tx: tx,
              compactDashboardStyle: true,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WalletTransactionDetailScreen(tx: tx),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
