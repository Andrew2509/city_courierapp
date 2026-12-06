import 'dart:async';

import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/wallet/customer_wallet_service.dart';
import 'package:flutter/material.dart';

class CustomerWithdrawalStatusScreen extends StatefulWidget {
  final PayoutTransactionV1 initialPayout;
  final CustomerWalletService? service;

  const CustomerWithdrawalStatusScreen({
    super.key,
    required this.initialPayout,
    this.service,
  });

  @override
  State<CustomerWithdrawalStatusScreen> createState() =>
      _CustomerWithdrawalStatusScreenState();
}

class _CustomerWithdrawalStatusScreenState
    extends State<CustomerWithdrawalStatusScreen> with WidgetsBindingObserver {
  late final CustomerWalletService _service =
      widget.service ?? CustomerWalletService.instance;
  late PayoutTransactionV1 _payout = widget.initialPayout;
  bool _refreshing = false;
  Timer? _pollTimer;
  int _pollAttempts = 0;

  bool get _isInFlight {
    final s = _payout.status.trim().toLowerCase();
    return s == 'pending' || s == 'processing';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_isInFlight && _payout.provider.toLowerCase() != 'mock') {
      _scheduleNextPoll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus(silent: true);
    }
  }

  void _scheduleNextPoll() {
    if (!mounted || !_isInFlight || _pollAttempts >= 5) return;
    _pollAttempts++;
    _pollTimer = Timer(const Duration(seconds: 4), () async {
      await _refreshStatus(silent: true);
      if (mounted && _isInFlight) {
        _scheduleNextPoll();
      }
    });
  }

  Future<void> _refreshStatus({bool silent = false}) async {
    if (_refreshing) return;
    if (!silent && mounted) {
      setState(() => _refreshing = true);
    }
    try {
      final fresh = await _service.getWithdrawalDetail(_payout.id);
      if (!mounted) return;
      final changed = fresh.status != _payout.status;
      setState(() {
        _payout = fresh;
        _refreshing = false;
      });
      if (changed && !_isInFlight) {
        CityWalletUi.showWithdrawalOutcomeSnackBar(context, fresh);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _refreshing = false);
      if (!silent) {
        CityWalletUi.showSnackBar(
          context,
          e.toString(),
          backgroundColor: CityWalletUi.errorRed,
        );
      }
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${local.year} $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    final norm = _payout.status.trim().toLowerCase();
    final bool isCompleted = norm == 'completed' || norm == 'success';
    final bool isFailed = norm == 'failed' || norm == 'reversed';

    final Color accentColor = isCompleted
        ? CityWalletUi.successGreen
        : (isFailed ? CityWalletUi.errorRed : CityWalletUi.primaryColor);
    final IconData statusIcon = isCompleted
        ? Icons.check_circle_rounded
        : (isFailed ? Icons.error_rounded : Icons.schedule_rounded);
    final String headline = isCompleted
        ? 'Penarikan Berhasil Dikirim'
        : (isFailed
            ? 'Penarikan Gagal — Saldo Dikembalikan'
            : (_payout.requiresAction
                ? 'Membutuhkan Tindakan Lanjutan'
                : 'Dana Sedang Diproses Otomatis'));
    final String subtitle = isCompleted
        ? 'Dana telah dikirim melalui Xendit ke rekening/e-wallet tujuan Anda.'
        : (isFailed
            ? (_payout.failureReason?.isNotEmpty == true
                ? '${_payout.failureReason!} Saldo tersedia Anda telah dikembalikan.'
                : 'Pencairan gagal diproses. Saldo tersedia telah dikembalikan ke City Wallet.')
            : 'Permintaan telah diteruskan otomatis ke Xendit. Anda tetap dapat menutup aplikasi dan mengecek kembali kapan saja.');

    return Scaffold(
      backgroundColor: CityWalletUi.scaffoldBg(context),
      appBar: CityWalletUi.buildAppBar(
        context,
        title: 'Status & Detail Penarikan',
        actions: [
          IconButton(
            onPressed: _refreshing ? null : () => _refreshStatus(),
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Perbarui Status',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: CityWalletUi.primaryColor,
        onRefresh: () => _refreshStatus(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: CityWalletUi.cardDecoration(context, radius: 18),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(statusIcon, color: accentColor, size: 32),
                  ),
                  const SizedBox(height: 12),
                  WalletStatusChip(status: _payout.status),
                  const SizedBox(height: 10),
                  Text(
                    headline,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: CityWalletUi.ink(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: CityWalletUi.bodyStyle(context).copyWith(fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    formatRupiah(_payout.netAmount),
                    style: AppTypography.headline1.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: CityWalletUi.cardDecoration(context, radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rincian Penarikan',
                    style: CityWalletUi.sectionTitleStyle(context),
                  ),
                  const SizedBox(height: 10),
                  _detailRow(context, 'ID Penarikan', _payout.reference),
                  _detailRow(
                    context,
                    'Referensi Xendit',
                    _payout.providerReference ?? '-',
                  ),
                  _detailRow(context, 'Kanal Tujuan', _payout.channelCode),
                  _detailRow(context, 'Nomor Tujuan', _payout.accountNumberMasked),
                  _detailRow(context, 'Atas Nama', _payout.accountHolderName),
                  const Divider(height: 20),
                  _detailRow(
                    context,
                    'Nominal Penarikan',
                    formatRupiah(_payout.amount),
                  ),
                  _detailRow(
                    context,
                    'Biaya Transaksi',
                    formatRupiah(_payout.fee),
                  ),
                  _detailRow(
                    context,
                    'Dana Diterima',
                    formatRupiah(_payout.netAmount),
                  ),
                  const Divider(height: 20),
                  _detailRow(
                    context,
                    'Waktu Pengajuan',
                    _formatDate(_payout.submittedAt ?? _payout.createdAt),
                  ),
                  if (_payout.completedAt != null)
                    _detailRow(
                      context,
                      'Waktu Selesai',
                      _formatDate(_payout.completedAt),
                    ),
                  if (_payout.failedAt != null)
                    _detailRow(
                      context,
                      'Waktu Gagal',
                      _formatDate(_payout.failedAt),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_isInFlight)
              ElevatedButton.icon(
                onPressed: _refreshing ? null : () => _refreshStatus(),
                style: CityWalletUi.primaryButtonStyle(context: context),
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  _refreshing ? 'Menyinkronkan...' : 'Perbarui Status Sekarang',
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, true),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: CityWalletUi.bodyStyle(context).copyWith(fontSize: 12.5),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: CityWalletUi.cardTitleStyle(context).copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
