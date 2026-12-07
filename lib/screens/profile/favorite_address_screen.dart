import 'package:flutter/material.dart';
import 'package:city_courierapp/services/address_service.dart';
import 'package:city_courierapp/screens/home/shipping/add_sender_screen.dart';

class FavoriteAddressScreen extends StatefulWidget {
  final Future<List<Map<String, dynamic>>> Function()? addressesFetcher;

  const FavoriteAddressScreen({
    super.key,
    this.addressesFetcher,
  });

  @override
  State<FavoriteAddressScreen> createState() => _FavoriteAddressScreenState();
}

class _FavoriteAddressScreenState extends State<FavoriteAddressScreen> {
  static const Color _primaryOrange = Color(0xFFEA580C);
  static const Color _softOrangeBg = Color(0xFFFFF4ED);
  static const Color _inkPrimary = Color(0xFF111827);
  static const Color _inkSecondary = Color(0xFF4B5563);
  static const Color _chipInactiveBg = Color(0xFFF3F4F6);
  static const Color _dividerLight = Color(0xFFF1F5F9);

  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;
  bool _isLoading = true;
  bool _showFavoritesOnly = false;
  List<Map<String, dynamic>> _addresses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final raw =
        await (widget.addressesFetcher ?? AddressService.getAddresses)();
    final deduped = AddressService.deduplicateAddresses(raw);
    if (mounted) {
      setState(() {
        _addresses = deduped;
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visibleAddresses {
    if (!_showFavoritesOnly) return _addresses;
    return _addresses.where((a) => a['is_favorite'] == true).toList();
  }

  Future<void> _toggleFavorite(Map<String, dynamic> addr) async {
    final id = int.tryParse((addr['id'] ?? '').toString());
    if (id == null) return;
    final ok = await AddressService.toggleFavorite(id);
    if (ok && mounted) {
      setState(() => addr['is_favorite'] = !(addr['is_favorite'] == true));
    }
  }

  Future<void> _setAsDefault(Map<String, dynamic> addr) async {
    final id = int.tryParse((addr['id'] ?? '').toString());
    if (id == null) return;
    final updated = await AddressService.setDefaultAddress(id);
    if (updated != null && mounted) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alamat utama berhasil diperbarui'),
          backgroundColor: Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _delete(Map<String, dynamic> addr) async {
    final displayTitle = _resolveTitle(addr);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Alamat'),
        content: Text('Hapus alamat "$displayTitle"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final id = int.tryParse((addr['id'] ?? '').toString());
      if (id == null) return;
      final ok = await AddressService.deleteAddress(id);
      if (ok && mounted) {
        setState(() => _addresses.removeWhere((a) => a['id'] == addr['id']));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alamat berhasil dihapus'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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
      if (subdistrict.isNotEmpty && !lower.contains(subdistrict.toLowerCase())) {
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
    return Icons.location_on_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final bg = isDarkMode ? const Color(0xFF0F172A) : Colors.white;
    final visible = _visibleAddresses;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            _buildFilterAndAddBar(),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor:
                            AlwaysStoppedAnimation<Color>(_primaryOrange),
                      ),
                    )
                  : visible.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: _primaryOrange,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              thickness: 1,
                              color: isDarkMode
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : _dividerLight,
                            ),
                            itemBuilder: (_, i) => _buildAddressRow(visible[i]),
                          ),
                        ),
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
      padding: const EdgeInsets.fromLTRB(12, 12, 20, 14),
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
                    'Alamat Favorit',
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Kelola alamat yang sering kamu gunakan',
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

  Widget _buildFilterAndAddBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        children: [
          _buildFilterPill(
            key: const Key('favorite_address_filter_all'),
            label: 'Semua',
            active: !_showFavoritesOnly,
            onTap: () => setState(() => _showFavoritesOnly = false),
          ),
          const SizedBox(width: 10),
          _buildFilterPill(
            key: const Key('favorite_address_filter_fav'),
            label: 'Favorit',
            active: _showFavoritesOnly,
            onTap: () => setState(() => _showFavoritesOnly = true),
          ),
          const Spacer(),
          InkWell(
            key: const Key('favorite_address_add_button'),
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
    final inactiveText =
        isDarkMode ? Colors.grey.shade200 : _inkPrimary;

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

  Widget _buildAddressRow(Map<String, dynamic> addr) {
    final isFav = addr['is_favorite'] == true;
    final isDefault = addr['is_default'] == true;
    final title = _resolveTitle(addr);
    final addressBody = _resolveAddressBody(addr);
    final leadingIcon = _resolveLeadingIcon(addr);
    final isHighlighted = isDefault ||
        title.toLowerCase() == 'rumah' ||
        addr['is_profile_home'] == true;
    final notes = (addr['notes'] ?? '').toString().trim();

    final circleBg = isHighlighted
        ? (isDarkMode
            ? _primaryOrange.withValues(alpha: 0.18)
            : _softOrangeBg)
        : (isDarkMode ? const Color(0xFF1E293B) : _chipInactiveBg);
    final iconColor = isHighlighted
        ? _primaryOrange
        : (isDarkMode ? Colors.grey.shade200 : _inkPrimary);
    final titleColor = isDarkMode ? Colors.white : _inkPrimary;
    final bodyColor = isDarkMode ? Colors.grey.shade400 : _inkSecondary;

    return Padding(
      key: Key('favorite_address_card_${addr['id'] ?? ''}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ikon bulat lembut (Rumah: oranye lembut, lainnya: abu lembut)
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
          // Informasi label, badge Alamat Utama, dan alamat lengkap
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
                const SizedBox(height: 5),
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
          const SizedBox(width: 4),
          // Menu titik tiga (opsi jadikan utama, favorit, hapus)
          PopupMenuButton<String>(
            key: Key('favorite_address_menu_${addr['id'] ?? ''}'),
            color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
            surfaceTintColor: Colors.transparent,
            shadowColor: const Color(0x26000000),
            elevation: 4,
            icon: Icon(
              Icons.more_vert_rounded,
              color: isDarkMode ? Colors.grey.shade400 : const Color(0xFF374151),
              size: 20,
            ),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isDarkMode
                    ? const Color(0xFF334155)
                    : const Color(0xFFE5E7EB),
              ),
            ),
            onSelected: (action) {
              if (action == 'set_default') {
                _setAsDefault(addr);
              } else if (action == 'toggle_favorite') {
                _toggleFavorite(addr);
              } else if (action == 'delete') {
                _delete(addr);
              }
            },
            itemBuilder: (context) => [
              if (!isDefault)
                const PopupMenuItem<String>(
                  value: 'set_default',
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: _primaryOrange,
                      ),
                      SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Jadikan Alamat Utama',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem<String>(
                value: 'toggle_favorite',
                child: Row(
                  children: [
                    Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border,
                      size: 18,
                      color: isFav
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF4B5563),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        isFav ? 'Hapus dari Favorit' : 'Tambahkan ke Favorit',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFDC2626),
                    ),
                    SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Hapus Alamat',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Color(0xFFDC2626)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openAddScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddSenderScreen()),
    );
    if (result != null) _load();
  }
}
