import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/add_sender_screen.dart';
import 'package:city_courierapp/services/address_service.dart';

class SelectSenderScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final Future<List<Map<String, dynamic>>> Function()? addressesFetcher;

  const SelectSenderScreen({
    super.key,
    this.title = 'Pilih Pengirim',
    this.subtitle = 'Pilih pengirim untuk pengiriman',
    this.addressesFetcher,
  });

  @override
  State<SelectSenderScreen> createState() => _SelectSenderScreenState();
}

class _SelectSenderScreenState extends State<SelectSenderScreen> {
  static const Color _primaryOrange = Color(0xFFEA580C);
  static const Color _softOrangeBg = Color(0xFFFFF4ED);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _chipInactiveBg = Color(0xFFF3F4F6);
  static const Color _dividerLight = Color(0xFFF1F5F9);

  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;
  bool _showFavoritesOnly = false;
  bool _isLoading = true;
  String _searchQuery = '';
  late final TextEditingController _searchController;

  List<Map<String, dynamic>> _addresses = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _loadAddresses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    setState(() => _isLoading = true);
    final raw =
        await (widget.addressesFetcher ?? AddressService.getAddresses)();
    final result = AddressService.deduplicateAddresses(raw);
    if (mounted) {
      setState(() {
        _addresses = result;
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    var list = _showFavoritesOnly
        ? _addresses.where((a) => a['is_favorite'] == true).toList()
        : _addresses;

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where(
            (a) =>
                (a['label'] ?? '').toString().toLowerCase().contains(q) ||
                (a['name'] ?? '').toString().toLowerCase().contains(q) ||
                (a['phone'] ?? '').toString().toLowerCase().contains(q) ||
                (a['address'] ?? '').toString().toLowerCase().contains(q) ||
                (a['subdistrict_name'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(q) ||
                (a['city_name'] ?? '').toString().toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  Future<void> _toggleFavorite(Map<String, dynamic> addr) async {
    final id = int.tryParse((addr['id'] ?? '').toString());
    if (id == null) return;
    final ok = await AddressService.toggleFavorite(id);
    if (ok && mounted) {
      setState(() {
        addr['is_favorite'] = !(addr['is_favorite'] == true);
      });
    }
  }

  void _selectSender(Map<String, dynamic> raw) {
    final normalized = <String, dynamic>{
      ...raw,
      'isFavorite': raw['is_favorite'] == true,
      'kecamatan_name': raw['subdistrict_name'],
    };
    Navigator.pop(context, normalized);
  }

  Future<void> _openAddScreen() async {
    final isReceiver = widget.title.toLowerCase().contains('penerima');
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddSenderScreen(
          title: isReceiver ? 'Tambah Penerima Baru' : 'Tambah Pengirim Baru',
          subtitle: isReceiver
              ? 'Lengkapi data penerima & alamat tujuan'
              : 'Lengkapi data pengirim & alamat penjemputan',
          pickerTitle:
              isReceiver ? 'Set lokasi pengiriman' : 'Set lokasi penjemputan',
          isReceiver: isReceiver,
        ),
      ),
    );
    if (result != null && result is Map<String, dynamic>) {
      if (!mounted) return;
      _selectSender(result);
    }
  }

  String _resolveTitle(Map<String, dynamic> addr) {
    final label = (addr['label'] ?? '').toString().trim();
    if (label.isNotEmpty) return label;
    if (addr['is_profile_home'] == true) return 'Rumah';
    final name = (addr['name'] ?? '').toString().trim();
    return name.isNotEmpty ? name : 'Alamat Tersimpan';
  }

  String _resolveAddressBody(Map<String, dynamic> addr) {
    final rawAddress = (addr['address'] ?? '').toString().trim();
    final subdistrict = (addr['subdistrict_name'] ?? '').toString().trim();
    final city = (addr['city_name'] ?? '').toString().trim();
    final province = (addr['province_name'] ?? '').toString().trim();
    final postal = (addr['postal_code'] ?? '').toString().trim();

    if (rawAddress.isNotEmpty) {
      final lower = rawAddress.toLowerCase();
      final extras = <String>[];
      if (subdistrict.isNotEmpty &&
          !lower.contains(subdistrict.toLowerCase())) {
        extras.add(subdistrict);
      }
      if (city.isNotEmpty && !lower.contains(city.toLowerCase())) {
        extras.add(city);
      }
      if (province.isNotEmpty && !lower.contains(province.toLowerCase())) {
        extras.add(province);
      }
      if (postal.isNotEmpty && !lower.contains(postal.toLowerCase())) {
        extras.add(postal);
      }
      if (extras.isEmpty) return rawAddress;
      return '$rawAddress, ${extras.join(', ')}';
    }

    final fallback = [
      if (subdistrict.isNotEmpty) subdistrict,
      if (city.isNotEmpty) city,
      if (province.isNotEmpty) province,
      if (postal.isNotEmpty) postal,
    ].join(', ');
    return fallback.isNotEmpty ? fallback : '-';
  }

  IconData _resolveLeadingIcon(Map<String, dynamic> addr) {
    final titleLower = _resolveTitle(addr).toLowerCase();
    if (titleLower.contains('rumah') || addr['is_profile_home'] == true) {
      return Icons.home_outlined;
    }
    if (titleLower.contains('kantor') ||
        titleLower.contains('office') ||
        titleLower.contains('kerja')) {
      return Icons.work_outline_rounded;
    }
    if ((addr['label'] ?? '').toString().trim().isEmpty &&
        (addr['name'] ?? '').toString().trim().isNotEmpty) {
      return Icons.person_outline_rounded;
    }
    return Icons.location_on_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final bg = isDarkMode ? const Color(0xFF0F172A) : Colors.white;
    final list = _filtered;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            _buildSearchBar(),
            _buildFilterAndAddBar(),
            const SizedBox(height: 6),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor:
                            AlwaysStoppedAnimation<Color>(_primaryOrange),
                      ),
                    )
                  : _buildSenderList(list),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final titleColor = isDarkMode ? Colors.white : _inkPrimary;
    final subtitleColor =
        isDarkMode ? Colors.grey.shade400 : _inkSecondary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_rounded, color: titleColor, size: 24),
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.subtitle,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDarkMode
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFFE5E7EB),
          ),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v),
          style: TextStyle(
            color: isDarkMode ? Colors.white : _inkPrimary,
            fontSize: 13.5,
          ),
          decoration: InputDecoration(
            hintText: 'Cari nama, telepon, atau alamat...',
            hintStyle: TextStyle(
              color: isDarkMode ? Colors.grey.shade500 : const Color(0xFF9CA3AF),
              fontSize: 13.5,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: isDarkMode ? Colors.grey.shade400 : const Color(0xFF9CA3AF),
              size: 20,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: const Color(0xFF9CA3AF),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            isDense: true,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterAndAddBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
      child: Row(
        children: [
          _buildFilterPill(
            key: const Key('select_sender_filter_all'),
            label: 'Semua',
            active: !_showFavoritesOnly,
            onTap: () => setState(() => _showFavoritesOnly = false),
          ),
          const SizedBox(width: 10),
          _buildFilterPill(
            key: const Key('select_sender_filter_fav'),
            label: 'Favorit',
            active: _showFavoritesOnly,
            onTap: () => setState(() => _showFavoritesOnly = true),
          ),
          const Spacer(),
          InkWell(
            key: const Key('select_sender_add_button'),
            onTap: _openAddScreen,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 44,
              height: 34,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.transparent : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _primaryOrange, width: 1.25),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: _primaryOrange,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPill({
    required Key key,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final inactiveBg =
        isDarkMode ? const Color(0xFF1E293B) : _chipInactiveBg;
    final inactiveText = isDarkMode ? Colors.grey.shade200 : _inkPrimary;

    return GestureDetector(
      key: key,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
        decoration: BoxDecoration(
          color: active ? _primaryOrange : inactiveBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : inactiveText,
          ),
        ),
      ),
    );
  }

  Widget _buildSenderList(List<Map<String, dynamic>> list) {
    if (list.isEmpty) {
      return _buildEmpty();
    }

    return RefreshIndicator(
      onRefresh: _loadAddresses,
      color: _primaryOrange,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        itemCount: list.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          thickness: 1,
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.08)
              : _dividerLight,
        ),
        itemBuilder: (_, i) => _buildAddressRow(list[i]),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: _softOrangeBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_outlined,
                size: 32,
                color: _primaryOrange,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _showFavoritesOnly
                  ? 'Belum ada alamat favorit'
                  : 'Belum ada alamat tersimpan',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: isDarkMode ? Colors.white : _inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tekan tombol "+" di kanan atas untuk menambahkan alamat baru.',
              style: TextStyle(
                fontSize: 13,
                color: isDarkMode ? Colors.grey.shade400 : _inkSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressRow(Map<String, dynamic> sender) {
    final name = (sender['name'] ?? '').toString().trim();
    final phone = (sender['phone'] ?? '').toString().trim();
    final isFavorite = sender['is_favorite'] == true;
    final isDefault = sender['is_default'] == true;
    final title = _resolveTitle(sender);
    final addressBody = _resolveAddressBody(sender);
    final leadingIcon = _resolveLeadingIcon(sender);
    final notes = (sender['notes'] ?? '').toString().trim();
    final isHighlighted = isDefault ||
        title.toLowerCase() == 'rumah' ||
        sender['is_profile_home'] == true;

    final circleBg = isHighlighted
        ? (isDarkMode ? _primaryOrange.withValues(alpha: 0.18) : _softOrangeBg)
        : (isDarkMode ? const Color(0xFF1E293B) : _chipInactiveBg);
    final iconColor = isHighlighted
        ? _primaryOrange
        : (isDarkMode ? Colors.grey.shade200 : _inkPrimary);
    final titleColor = isDarkMode ? Colors.white : _inkPrimary;
    final bodyColor = isDarkMode ? Colors.grey.shade400 : _inkSecondary;

    final contactParts = [
      if (name.isNotEmpty && name.toLowerCase() != title.toLowerCase()) name,
      if (phone.isNotEmpty) phone,
    ].join(' • ');

    return InkWell(
      key: Key('select_sender_card_${sender['id'] ?? ''}'),
      onTap: () => _selectSender(sender),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(leadingIcon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      if (isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? _primaryOrange.withValues(alpha: 0.18)
                                : _softOrangeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Alamat Utama',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _primaryOrange,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (contactParts.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      contactParts,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: isDarkMode
                            ? Colors.grey.shade300
                            : const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    addressBody,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: bodyColor,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Patokan: $notes',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDarkMode
                            ? Colors.grey.shade500
                            : const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => _toggleFavorite(sender),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: Icon(
                isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
                color: isFavorite
                    ? const Color(0xFFDC2626)
                    : Colors.grey.shade400,
                size: 20,
              ),
              tooltip: isFavorite ? 'Hapus favorit' : 'Tandai favorit',
            ),
          ],
        ),
      ),
    );
  }
}
