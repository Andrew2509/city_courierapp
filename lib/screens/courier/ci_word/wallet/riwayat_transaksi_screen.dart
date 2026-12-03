import 'package:flutter/material.dart';

import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/models/wallet/wallet_models.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/transaction_detail_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/widgets/wallet_history_tile.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/services/wallet/courier_wallet_v1_service.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';

/// Riwayat Transaksi Dompet.
///
/// Sumber data utama: GET /api/courier/wallet/history dan digabung (deduplikasi)
/// dengan GET /api/v1/courier/wallet/payouts agar penarikan v1 selalu tampil
/// di tab Semua & Penarikan meski backend lama belum sinkron.
class RiwayatTransaksiScreen extends StatefulWidget {
  final String initialFilter;
  final CourierWalletV1Service? v1Service;
  final Future<Map<String, dynamic>> Function({
    int page,
    String? filter,
    String? status,
  })?
  historyFetcher;

  const RiwayatTransaksiScreen({
    super.key,
    this.initialFilter = 'all',
    this.v1Service,
    this.historyFetcher,
  });

  @override
  State<RiwayatTransaksiScreen> createState() => _RiwayatTransaksiScreenState();
}

class _RiwayatTransaksiScreenState extends State<RiwayatTransaksiScreen> {
  static const _typeFilters = <String, String>{
    'all': 'Semua',
    'earning': 'Pendapatan',
    'withdrawal': 'Penarikan',
  };

  static const _statusFilters = <String?, String>{
    null: 'Semua status',
    'success': 'Berhasil',
    'processing': 'Diproses',
    'pending': 'Menunggu',
    'failed': 'Gagal',
    'cancelled': 'Dibatalkan',
  };

  late String _filter;
  String? _status;
  late final CourierWalletV1Service _v1Service =
      widget.v1Service ?? CourierWalletV1Service.instance;

  final List<WalletHistoryItem> _items = [];
  int _page = 1;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _load();
  }

  Future<Map<String, dynamic>> _fetchHistoryPage(int page) {
    final fetcher = widget.historyFetcher;
    if (fetcher != null) {
      return fetcher(page: page, filter: _filter, status: _status);
    }
    return WalletService.getHistory(
      page: page,
      filter: _filter,
      status: _status,
    );
  }

  Future<List<PayoutTransactionV1>?> _fetchV1PayoutsIfNeeded() async {
    if (_filter == 'earning') return null;
    if (widget.historyFetcher != null && widget.v1Service == null) return null;
    try {
      final res = await _v1Service.getPayouts(page: 1);
      return res.items;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final results = await Future.wait<dynamic>([
      _fetchHistoryPage(1),
      _fetchV1PayoutsIfNeeded(),
    ]);

    if (!mounted) return;

    final result = results[0] as Map<String, dynamic>;
    final v1Payouts = results[1] as List<PayoutTransactionV1>?;
    final legacyOk = result['success'] == true;
    final legacyItems = legacyOk
        ? (result['items'] as List<WalletHistoryItem>)
        : const <WalletHistoryItem>[];

    setState(() {
      _isLoading = false;

      if (legacyOk || v1Payouts != null) {
        final merged = WalletService.mergeHistoryWithPayouts(
          historyItems: legacyItems,
          payouts: v1Payouts ?? const <PayoutTransactionV1>[],
          filter: _filter,
          status: _status,
        );
        _items
          ..clear()
          ..addAll(merged);
        _page = 1;
        _hasMore = legacyOk && result['hasMore'] == true;
      } else {
        _items.clear();
        _hasMore = false;
        _error =
            result['message']?.toString() ?? 'Gagal memuat riwayat transaksi';
      }
    });
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    final nextPage = _page + 1;
    final result = await _fetchHistoryPage(nextPage);

    if (!mounted) return;

    setState(() {
      _isLoadingMore = false;

      if (result['success'] == true) {
        final existingIds = _items.map((e) => e.id).toSet();
        final nextItems = (result['items'] as List<WalletHistoryItem>).where(
          (item) => !existingIds.contains(item.id),
        );
        _items.addAll(nextItems);
        _page = nextPage;
        _hasMore = result['hasMore'] == true;
      } else {
        CityWalletUi.showSnackBar(
          context,
          result['message']?.toString() ?? 'Gagal memuat transaksi berikutnya',
          backgroundColor: CityWalletUi.errorRed,
        );
      }
    });
  }

  Future<void> _pickStatus() async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: CityWalletUi.cardBg(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Filter status',
                style: CityWalletUi.sectionTitleStyle(sheetContext),
              ),
            ),
            const SizedBox(height: 4),
            for (final entry in _statusFilters.entries)
              ListTile(
                dense: true,
                title: Text(
                  entry.value,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13.5,
                    fontWeight: entry.key == _status
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: CityWalletUi.ink(sheetContext),
                  ),
                ),
                trailing: entry.key == _status
                    ? const Icon(
                        Icons.check,
                        size: 18,
                        color: CityWalletUi.primaryColor,
                      )
                    : null,
                onTap: () => Navigator.pop(context, entry.key ?? '__all__'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (selected == null) return;

    setState(() {
      _status = selected == '__all__' ? null : selected;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CityWalletUi.scaffoldBg(context),
      appBar: CityWalletUi.buildAppBar(
        context,
        title: 'Riwayat Transaksi',
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _load,
            icon: Icon(
              Icons.refresh,
              color: CityWalletUi.ink(context),
              size: 20,
            ),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(context),
          Divider(height: 1, color: CityWalletUi.lineColor(context)),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    return Container(
      color: CityWalletUi.cardBg(context),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              scrollDirection: Axis.horizontal,
              itemCount: _typeFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final entry = _typeFilters.entries.elementAt(index);
                return _buildTypeChip(entry.key, entry.value);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickStatus,
                  icon: const Icon(Icons.filter_list, size: 16),
                  label: Text(
                    _statusFilters[_status] ?? 'Semua status',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _status == null
                        ? CityWalletUi.secondaryInk(context)
                        : CityWalletUi.primaryColor,
                    backgroundColor: CityWalletUi.cardBg(context),
                    side: BorderSide(
                      color: _status == null
                          ? CityWalletUi.lineColor(context)
                          : CityWalletUi.primaryColor,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const Spacer(),
                if (!_isLoading && _items.isNotEmpty)
                  Text(
                    '${_items.length} transaksi',
                    style: CityWalletUi.captionStyle(
                      context,
                    ).copyWith(fontSize: 11.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(String value, String label) {
    final selected = _filter == value;

    return ChoiceChip(
      label: Text(
        label,
        style: AppTypography.caption.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected
              ? CityWalletUi.primaryColor
              : CityWalletUi.inkSecondary,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: CityWalletUi.primaryColor.withValues(alpha: 0.10),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? CityWalletUi.primaryColor : const Color(0xFFE2E8F0),
        width: selected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) {
        if (_filter == value) return;
        setState(() => _filter = value);
        _load();
      },
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: CityWalletUi.primaryColor),
      );
    }

    if (_error != null) {
      return WalletErrorState(message: _error!, onRetry: _load);
    }

    if (_items.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      color: CityWalletUi.primaryColor,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return _buildFooter();
          }

          final item = _items[index];
          final previous = index > 0 ? _items[index - 1] : null;
          final showHeader =
              previous?.createdAt == null ||
              item.createdAt == null ||
              !_sameDay(previous!.createdAt!, item.createdAt!);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showHeader)
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                  child: Text(
                    _dateHeader(item.createdAt),
                    style: CityWalletUi.captionStyle(context).copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              WalletHistoryTile(
                item: item,
                cardStyle: true,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TransactionDetailScreen(
                        item: item,
                        v1Service: _v1Service,
                      ),
                    ),
                  );
                  if (mounted) await _load();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: CityWalletUi.primaryColor,
            ),
          ),
        ),
      );
    }

    if (!_hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: Text(
            'Semua transaksi sudah ditampilkan',
            style: CityWalletUi.captionStyle(context).copyWith(fontSize: 11.5),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: OutlinedButton(
        onPressed: _loadMore,
        style: CityWalletUi.secondaryButtonStyle(context: context).copyWith(
          foregroundColor: const WidgetStatePropertyAll(
            CityWalletUi.primaryColor,
          ),
        ),
        child: const Text('Muat Lebih Banyak'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 60),
        Icon(
          Icons.receipt_long_outlined,
          size: 46,
          color: CityWalletUi.mutedInk(context),
        ),
        const SizedBox(height: 10),
        Text(
          'Belum ada transaksi',
          textAlign: TextAlign.center,
          style: CityWalletUi.cardTitleStyle(
            context,
          ).copyWith(color: CityWalletUi.secondaryInk(context)),
        ),
        const SizedBox(height: 4),
        Text(
          'Transaksi pendapatan dan penarikan Anda akan muncul di sini.',
          textAlign: TextAlign.center,
          style: CityWalletUi.captionStyle(
            context,
          ).copyWith(fontSize: 12, height: 1.4),
        ),
      ],
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dateHeader(DateTime? value) {
    if (value == null) return 'Tanpa tanggal';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(value.year, value.month, value.day);
    final diff = today.difference(day).inDays;

    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }
}
