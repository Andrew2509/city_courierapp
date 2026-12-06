import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/wallet/courier_income_calculator.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';

/// Halaman Detail Pendapatan / Detail Transaksi Dompet Courier.
///
/// Memisahkan dengan tegas:
/// - Total ongkos kirim (gross) vs komisi/potongan platform vs pendapatan bersih kurir
/// - Informasi transaksi (ID transaksi, ID order, waktu WIB, status)
/// - Detail pengiriman (pengirim/penerima, penjemputan, tujuan) hanya jika tersedia
/// - Alur sinkronisasi status resmi untuk penarikan DANA/Xendit yang masih pending.
class TransactionDetailScreen extends StatefulWidget {
  final WalletHistoryItem item;
  final CourierWalletV1Service? v1Service;

  const TransactionDetailScreen({
    super.key,
    required this.item,
    this.v1Service,
  });

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  static const Color _primary = Color(0xFFFF5A00);
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF64748B);
  static const Color _green = Color(0xFF16A34A);
  static const Color _neutralBg = Color(0xFFF8FAFC);

  late final CourierWalletV1Service _v1Service =
      widget.v1Service ?? CourierWalletV1Service.instance;
  late String _status;
  late String _statusLabel;
  String? _providerReference;
  String? _failureReason;
  DateTime? _processedAt;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _status = widget.item.status;
    _statusLabel = widget.item.statusLabel;
    _providerReference = widget.item.reference;
    _processedAt = widget.item.processedAt;
    _failureReason = widget.item.isWithdrawal ? widget.item.description : null;
  }

  Future<void> _syncStatus() async {
    final withdrawalId = widget.item.withdrawalId;
    final payoutId = widget.item.payoutId;
    if ((withdrawalId == null && payoutId == null) || _isSyncing) return;

    setState(() => _isSyncing = true);

    if (payoutId != null) {
      try {
        final detail = await _v1Service.getPayoutDetail(payoutId);
        if (!mounted) return;
        final synced = WalletHistoryItem.fromPayoutV1(detail.payout);
        setState(() {
          _isSyncing = false;
          _status = synced.status;
          _statusLabel = synced.statusLabel;
          _providerReference = synced.reference;
          _processedAt = synced.processedAt;
          _failureReason = synced.description;
        });
        final syncedNorm = WalletHistoryItem.normalizeStatus(synced.status);
        final snackColor = switch (syncedNorm) {
          'success' => CityWalletUi.successGreen,
          'failed' || 'cancelled' => CityWalletUi.errorRed,
          _ => const Color(0xFFD97706),
        };
        CityWalletUi.showSnackBar(
          context,
          'Status terbaru: $_statusLabel',
          backgroundColor: snackColor,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSyncing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
      return;
    }

    final result = await WalletService.getWithdrawalStatus('$withdrawalId');
    if (!mounted) return;

    setState(() {
      _isSyncing = false;
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final norm = WalletHistoryItem.fromJson({
          'id': 'wd-$withdrawalId',
          'kind': 'withdrawal',
          'title': widget.item.title,
          'amount': -(data['amount'] ?? widget.item.amount.abs()),
          'fee': data['fee'],
          'net_amount': data['net_amount'],
          'status': data['status'],
          'status_label': WalletHistoryItem.statusLabelFor(
            data['status']?.toString() ?? 'pending',
          ),
          'reference': data['provider_reference'],
          'destination': data['account_number'],
          'provider': data['provider'],
          'created_at': data['created_at'],
          'processed_at': data['processed_at'],
        });
        _status = norm.status;
        _statusLabel = norm.statusLabel;
        _providerReference = norm.reference;
        _processedAt = norm.processedAt;
        _failureReason = data['failure_reason']?.toString();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['success'] == true
              ? 'Status terbaru: $_statusLabel'
              : (result['message']?.toString() ??
                    'Gagal memeriksa status penarikan'),
        ),
        backgroundColor: result['success'] == true
            ? const Color(0xFF16A34A)
            : Colors.red,
      ),
    );
  }

  void _shareTransaction() {
    final item = widget.item;
    final sign = item.isIncoming ? '+' : '-';
    final ts = item.createdAt ?? item.processedAt;
    final lines = <String>[
      item.isWithdrawal
          ? 'Bukti Penarikan City Courier'
          : 'Rincian Pendapatan City Courier',
      'Judul: ${item.title}',
      'Status: $_statusLabel',
      if ((_providerReference ?? item.id).isNotEmpty)
        'ID Transaksi: ${_providerReference ?? item.id}',
      if (item.orderNumber != null || item.orderId != null)
        'ID Order: ${item.orderNumber ?? '#${item.orderId}'}',
      if (ts != null)
        'Tanggal: ${CourierIncomeCalculator.formatShortDateTimeWib(ts)}',
      'Nominal: $sign${formatRupiah(item.amount.abs())}',
    ];
    Clipboard.setData(ClipboardData(text: lines.join('\n'))).catchError((_) {});
    CityWalletUi.showSnackBar(
      context,
      'Rincian transaksi disalin, siap dibagikan.',
      backgroundColor: CityWalletUi.successGreen,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final normalized = WalletHistoryItem.normalizeStatus(_status);
    final canSync =
        item.isWithdrawal &&
        (item.withdrawalId != null || item.payoutId != null) &&
        const ['pending', 'processing'].contains(normalized);

    return Scaffold(
      backgroundColor: _neutralBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: _ink),
        ),
        title: Text(
          item.isWithdrawal ? 'Detail Penarikan' : 'Detail Pendapatan',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        centerTitle: true,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusBanner(item, normalized),
            const SizedBox(height: 14),
            _buildTransactionInfoCard(item, normalized),
            if (_hasShippingDetails(item)) ...[
              const SizedBox(height: 12),
              _buildShippingDetailCard(item),
            ],
            const SizedBox(height: 12),
            _buildBreakdownCard(item),
            if (canSync) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSyncing ? null : _syncStatus,
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _primary,
                          ),
                        )
                      : const Icon(Icons.sync, size: 18),
                  label: Text(
                    _isSyncing
                        ? 'Memeriksa...'
                        : 'Perbarui Status dari ${item.provider ?? 'DANA'}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primary,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: WalletReceiptBottomActions(
        onShare: _shareTransaction,
        onDone: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildStatusBanner(WalletHistoryItem item, String normalized) {
    final (bg, accent, heading, icon) = switch (normalized) {
      'success' => (
          const Color(0xFFECFDF5),
          _green,
          item.isWithdrawal ? 'Penarikan Berhasil' : 'Pendapatan Diterima',
          Icons.check_circle_rounded,
        ),
      'processing' || 'pending' => (
          const Color(0xFFFFFBEB),
          const Color(0xFFD97706),
          item.isWithdrawal ? 'Penarikan Diproses' : 'Menunggu Settlement',
          Icons.schedule_rounded,
        ),
      _ => (
          const Color(0xFFFEF2F2),
          const Color(0xFFDC2626),
          item.isWithdrawal ? 'Penarikan Gagal' : 'Transaksi Gagal',
          Icons.cancel_rounded,
        ),
    };

    final orderRef = item.orderNumber ??
        (item.orderId != null ? '#${item.orderId}' : null);
    final subtitle = (_failureReason ?? '').trim().isNotEmpty
        ? _failureReason!.trim()
        : item.isWithdrawal
            ? 'Penarikan dana ke ${item.provider ?? 'rekening tujuan'}.'
            : (orderRef != null
                  ? 'Pendapatan dari order $orderRef tercatat pada saldo dompet Anda.'
                  : item.title);

    final sign = item.isIncoming ? '+' : '-';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$sign${formatRupiah(item.amount.abs())}',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: item.isIncoming ? _green : _ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionInfoCard(WalletHistoryItem item, String normalized) {
    final ts = item.createdAt ?? item.processedAt;
    final txId = (_providerReference ?? '').trim().isNotEmpty
        ? _providerReference!
        : item.id;
    final orderText = item.orderNumber ??
        (item.orderId != null ? '#${item.orderId}' : null);

    return _sectionCard(
      title: 'Informasi Transaksi',
      children: [
        _infoRow('ID Transaksi', txId),
        if (orderText != null) _infoRow('ID Order', orderText),
        if (ts != null)
          _infoRow(
            'Tanggal & Waktu',
            CourierIncomeCalculator.formatShortDateTimeWib(ts),
          ),
        if (_processedAt != null)
          _infoRow(
            'Waktu Diproses',
            CourierIncomeCalculator.formatShortDateTimeWib(_processedAt!),
          ),
        _statusBadgeRow(normalized),
      ],
    );
  }

  bool _hasShippingDetails(WalletHistoryItem item) {
    return (item.senderName ?? '').isNotEmpty ||
        (item.receiverName ?? '').isNotEmpty ||
        (item.pickupAddress ?? '').isNotEmpty ||
        (item.deliveryAddress ?? '').isNotEmpty;
  }

  Widget _buildShippingDetailCard(WalletHistoryItem item) {
    return _sectionCard(
      title: 'Detail Pengiriman',
      children: [
        if ((item.senderName ?? '').isNotEmpty)
          _infoRow('Pengirim', item.senderName!),
        if ((item.receiverName ?? '').isNotEmpty)
          _infoRow('Penerima', item.receiverName!),
        if ((item.pickupAddress ?? '').isNotEmpty)
          _infoRow('Penjemputan', item.pickupAddress!),
        if ((item.deliveryAddress ?? '').isNotEmpty)
          _infoRow('Tujuan', item.deliveryAddress!),
      ],
    );
  }

  Widget _buildBreakdownCard(WalletHistoryItem item) {
    if (item.isWithdrawal) {
      return _sectionCard(
        title: 'Rincian Penarikan',
        children: [
          _infoRow('Metode Pencairan', item.provider ?? 'DANA'),
          _infoRow('Nomor Tujuan', item.destination ?? '-'),
          if ((item.accountName ?? '').isNotEmpty)
            _infoRow('Nama Penerima', item.accountName!),
          _infoRow(
            'Nominal Diminta',
            formatRupiah(item.amount.abs()),
          ),
          _infoRow('Biaya Admin', formatRupiah(item.fee)),
          const Divider(height: 18, color: Color(0xFFE2E8F0)),
          _highlightRow(
            'Dana Diterima',
            formatRupiah(
              item.netAmount > 0 ? item.netAmount : item.amount.abs(),
            ),
            _ink,
          ),
        ],
      );
    }

    final gross = item.grossAmount;
    final comm = item.commissionAmount;
    final rate = item.commissionRate;
    final net = item.netAmount > 0 ? item.netAmount : item.amount.abs();

    return _sectionCard(
      title: 'Rincian Pendapatan',
      children: [
        if (gross != null && gross > 0)
          _infoRow(
            'Total Ongkos Kirim',
            formatRupiah(gross),
          ),
        if (comm != null && comm > 0)
          _infoRow(
            rate != null
                ? 'Komisi Platform (${rate.toStringAsFixed(0)}%)'
                : 'Komisi Platform',
            '-${formatRupiah(comm)}',
            valueColor: const Color(0xFFDC2626),
          ),
        if ((item.payoutMethod ?? '').isNotEmpty)
          _infoRow('Status Pencairan', item.payoutMethod!),
        const Divider(height: 18, color: Color(0xFFE2E8F0)),
        _highlightRow(
          'Pendapatan Courier',
          formatRupiah(net),
          _green,
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: _muted),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: valueColor ?? _ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _highlightRow(String label, String value, Color valueColor) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _statusBadgeRow(String normalized) {
    final (bg, fg) = switch (normalized) {
      'success' => (const Color(0xFFDCFCE7), _green),
      'processing' || 'pending' => (
          const Color(0xFFFEF3C7),
          const Color(0xFFD97706),
        ),
      _ => (const Color(0xFFFEE2E2), const Color(0xFFDC2626)),
    };

    return Row(
      children: [
        const SizedBox(
          width: 124,
          child: Text(
            'Status',
            style: TextStyle(fontSize: 12.5, color: _muted),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            _statusLabel,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ],
    );
  }
}
