import 'package:city_courierapp/core/config/app_colors.dart';
import 'package:city_courierapp/core/config/app_typography.dart';
import 'package:city_courierapp/core/utils/currency_format.dart';
import 'package:city_courierapp/screens/courier/ci_word/earnings/driver_earnings_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/home/driver_home_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/profile/driver_account_info_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/profile/driver_help_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/profile/driver_reviews_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/profile/driver_settings_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/shipment/driver_shipment_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/courier_withdrawal_v1_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/riwayat_transaksi_screen.dart';
import 'package:city_courierapp/screens/courier/ci_word/widgets/driver_bottom_navigation.dart';
import 'package:city_courierapp/screens/profile/keamanan_akun/account_security_screen.dart';
import 'package:city_courierapp/screens/profile/profile_screen.dart';
import 'package:city_courierapp/screens/wallet/widgets/wallet_ui_components.dart';
import 'package:city_courierapp/screens/widgets/profile/clear_cache_dialog.dart';
import 'package:city_courierapp/screens/widgets/profile/profile_logout_button.dart';
import 'package:city_courierapp/services/courier/courier_api_service.dart';
import 'package:city_courierapp/services/courier/courier_profile_service.dart';
import 'package:city_courierapp/services/storage/app_cache_service.dart';
import 'package:city_courierapp/services/wallet/wallet_service.dart';
import 'package:city_courierapp/widgets/common/city_courier_icon.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class DriverProfileScreen extends StatefulWidget {
  final bool fromPersonalProfile;
  final Map<String, dynamic>? initialProfileData;

  const DriverProfileScreen({
    super.key,
    this.fromPersonalProfile = false,
    this.initialProfileData,
  });

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  final AppCacheService _cacheService = AppCacheService.instance;

  bool _isLoading = true;
  bool _isWalletLoading = true;
  bool _isStatsLoading = true;
  bool _hideBalance = false;
  bool _isCourierMode = true;
  bool _isClearingCache = false;

  Map<String, dynamic>? _profileData;
  WalletBalance? _walletBalance;
  Map<String, dynamic> _courierStats = {};
  String _cacheSizeLabel = '0 B';
  String? _errorMessage;

  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    if (widget.initialProfileData != null) {
      _profileData = widget.initialProfileData;
      _isLoading = false;
    }
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadProfile(),
      _loadWallet(),
      _loadCourierStats(),
      _refreshCacheSize(),
    ]);
  }

  Future<void> _loadProfile() async {
    if (_profileData == null) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await CourierProfileService.getProfile();
      if (!mounted) return;
      setState(() {
        if (result['success'] == true) {
          _profileData = result['data'];
          _errorMessage = null;
        } else if (_profileData == null) {
          _errorMessage = result['message'];
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_profileData == null) {
          _errorMessage = e.toString();
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _loadWallet() async {
    if (mounted) {
      setState(() => _isWalletLoading = true);
    }
    try {
      final result = await WalletService.getWallet();
      if (!mounted) return;
      WalletBalance? parsed;
      final rawData = result['data'];
      if (result['success'] == true && rawData is WalletBalance) {
        parsed = rawData;
      } else if (result['success'] == true && rawData is Map<String, dynamic>) {
        parsed = WalletBalance.fromJson(rawData);
      }
      setState(() {
        if (parsed != null) _walletBalance = parsed;
        _isWalletLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isWalletLoading = false);
    }
  }

  Future<void> _loadCourierStats() async {
    if (mounted) {
      setState(() => _isStatsLoading = true);
    }
    try {
      final result = await CourierApiService.getCourierStats();
      if (!mounted) return;
      setState(() {
        if (result['success'] == true && result['data'] is Map) {
          _courierStats = Map<String, dynamic>.from(result['data'] as Map);
        }
        _isStatsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isStatsLoading = false);
    }
  }

  Future<void> _refreshCacheSize() async {
    try {
      final info = await _cacheService.inspectCache(silentOnError: true);
      if (!mounted) return;
      setState(() => _cacheSizeLabel = info.formattedSize);
    } catch (_) {
      // Ignore cache size lookup failure cleanly
    }
  }

  Future<void> _handleClearCache() async {
    if (_isClearingCache) return;
    setState(() => _isClearingCache = true);

    try {
      final latestInfo = await _cacheService.inspectCache(silentOnError: true);
      if (!mounted) return;
      setState(() => _cacheSizeLabel = latestInfo.formattedSize);

      final result = await ClearCacheDialog.show(
        context,
        cacheService: _cacheService,
        cacheSizeLabel: latestInfo.formattedSize,
      );

      if (!mounted || result == null) return;
      setState(() => _cacheSizeLabel = result.formattedRemainingSize);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: result.success
                ? const Color(0xFF16A34A)
                : const Color(0xFFDC2626),
            content: Text(
              result.success
                  ? 'Cache berhasil dibersihkan. Penyimpanan sementara aplikasi telah diperbarui.'
                  : (result.errorMessage ??
                      'Gagal membersihkan cache aplikasi. Silakan coba lagi.'),
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isClearingCache = false);
      }
    }
  }

  String _maskPhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Mitra Kurir';
    if (trimmed.length < 7) return trimmed;
    final prefix = trimmed.substring(0, 4);
    final suffix = trimmed.substring(trimmed.length - 2);
    return '$prefix••••••••$suffix';
  }

  String? _resolvePhotoUrl(Map<String, dynamic>? user) {
    final raw = (user?['photo_url'] ?? user?['photo'])?.toString().trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http')) return raw;
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return 'https://www.neonflux.my.id/storage$cleanPath';
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? 0}') ?? 0;
  }

  Future<void> _openAccountInfo() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DriverAccountInfoScreen(),
      ),
    );
    _loadProfile();
  }

  void _switchToPersonalAccount() {
    if (!_isCourierMode) return;
    setState(() => _isCourierMode = false);
    if (widget.fromPersonalProfile && Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const ProfileScreen(),
        ),
        (route) => route.isFirst,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFEC5B13);
    const bgLight = Color(0xFFF6F7F9);
    const bgDark = Color(0xFF0F172A);
    final surfaceColor = isDarkMode ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDarkMode
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE5E7EB);
    final textMain = isDarkMode ? Colors.white : const Color(0xFF0F172A);
    final textMuted =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: isDarkMode ? bgDark : bgLight,
      body: _errorMessage != null && _profileData == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CityCourierCustomIcon(
                      CourierIconKind.errorCircle,
                      size: 40,
                      color: AppColors.primaryOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat profil kurir',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textMain,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(color: textMuted),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAll,
              displacement: 80,
              color: primaryColor,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCustomerStyleHeader(primaryColor),
                    if (_hasEmptyFields())
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: _buildCompleteProfileBanner(
                          primaryColor,
                          surfaceColor,
                          textMain,
                          textMuted,
                        ),
                      ),
                    _buildCourierWalletCard(
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                    ),
                    _buildCourierStatsStrip(
                      primaryColor: primaryColor,
                      surfaceColor: surfaceColor,
                      borderColor: borderColor,
                      textMain: textMain,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionHeader('Akun & Keamanan', textMain),
                          const SizedBox(height: 10),
                          _buildCourierNavigationGrid(
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textMain: textMain,
                          ),
                          const SizedBox(height: 20),
                          _buildSectionHeader('Pengaturan Aplikasi', textMain),
                          const SizedBox(height: 10),
                          _buildSettingsList(
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textMain: textMain,
                            textMuted: textMuted,
                          ),
                          const SizedBox(height: 22),
                          ProfileLogoutButton(surfaceColor: surfaceColor),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: DriverBottomNavigation(
        currentIndex: 3,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const DriverHomeScreen()),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const DriverShipmentScreen(),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const DriverEarningsScreen(),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textMain) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        title,
        style: AppTypography.titleMedium.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: textMain,
        ),
      ),
    );
  }

  Widget _buildCustomerStyleHeader(Color primaryColor) {
    final user = _profileData?['user'] as Map<String, dynamic>?;
    final String name = (user?['name'] as String?)?.trim().isNotEmpty == true
        ? user!['name'].toString()
        : 'City Courier Driver';
    final String phone = _maskPhone((user?['phone'] ?? '').toString());
    final String? photoUrl = _resolvePhotoUrl(user);
    final double topInset = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF7A26),
            primaryColor,
            const Color(0xFFE04908),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: _DriverHeaderWavePainter(),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topInset + 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 268),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _switchToPersonalAccount,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: !_isCourierMode
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(100),
                                  boxShadow: !_isCourierMode
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.08,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : const [],
                                ),
                                child: Center(
                                  child: Text(
                                    'Akun Personal',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption.copyWith(
                                      color: !_isCourierMode
                                          ? primaryColor
                                          : Colors.white.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                if (_isCourierMode) return;
                                setState(() => _isCourierMode = true);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _isCourierMode
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(100),
                                  boxShadow: _isCourierMode
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.08,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : const [],
                                ),
                                child: Center(
                                  child: Text(
                                    'Akun Kurir',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption.copyWith(
                                      color: _isCourierMode
                                          ? primaryColor
                                          : Colors.white.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _openAccountInfo,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: photoUrl != null
                                  ? Image.network(
                                      photoUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: CityCourierCustomIcon(
                                          CourierIconKind.avatarUser,
                                          size: 52,
                                        ),
                                      ),
                                    )
                                  : const Center(
                                      child: CityCourierCustomIcon(
                                        CourierIconKind.avatarUser,
                                        size: 52,
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: -1,
                            right: -1,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: CityCourierCustomIcon(
                                  CourierIconKind.cameraEdit,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isLoading) ...[
                            Container(
                              width: 165,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 118,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ] else ...[
                            Text(
                              name,
                              style: AppTypography.titleMedium.copyWith(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              phone,
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourierWalletCard({
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
  }) {
    final String balanceText = _hideBalance
        ? 'Rp ••••••'
        : formatRupiah((_walletBalance?.availableBalance ?? 0).round());

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDarkMode
                ? Colors.white.withValues(alpha: 0.08)
                : borderColor.withValues(alpha: 0.65),
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(
                alpha: isDarkMode ? 0.14 : 0.12,
              ),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDarkMode ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverEarningsScreen(),
                    ),
                  ).then((_) => _loadWallet());
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFFF832B),
                        Color(0xFFEC5B13),
                        Color(0xFFE04808),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: const Center(
                                    child: CityCourierCustomIcon(
                                      CourierIconKind.wallet,
                                      size: 24,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dompet Kurir',
                                      style: AppTypography.titleSmall.copyWith(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        height: 1.15,
                                      ),
                                    ),
                                    Text(
                                      'Saldo Tersedia',
                                      style: AppTypography.caption.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: _isWalletLoading &&
                                          _walletBalance == null
                                      ? Container(
                                          width: 120,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.24,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                        )
                                      : FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            balanceText,
                                            style:
                                                AppTypography.headline1.copyWith(
                                              color: Colors.white,
                                              fontSize: 23,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  key: const Key('driver_wallet_eye_toggle'),
                                  onTap: () => setState(
                                    () => _hideBalance = !_hideBalance,
                                  ),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: CityCourierCustomIcon(
                                      _hideBalance
                                          ? CourierIconKind.eyeHidden
                                          : CourierIconKind.eyeVisible,
                                      color: Colors.white,
                                      size: 16,
                                      semanticLabel: _hideBalance
                                          ? 'Tampilkan saldo'
                                          : 'Sembunyikan saldo',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const WalletHeroIllustration(),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              color: surfaceColor,
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _QuickActionItem(
                      label: 'Tarik Dana',
                      isDarkMode: isDarkMode,
                      iconWidget: const CityCourierCustomIcon(
                        CourierIconKind.withdraw,
                        size: 28,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CourierWithdrawalV1Screen(),
                          ),
                        ).then((_) => _loadWallet());
                      },
                    ),
                    _verticalDivider(borderColor),
                    _QuickActionItem(
                      label: 'Pendapatan',
                      isDarkMode: isDarkMode,
                      iconWidget: const CityCourierCustomIcon(
                        CourierIconKind.wallet,
                        size: 28,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RiwayatTransaksiScreen(),
                          ),
                        ).then((_) => _loadWallet());
                      },
                    ),
                    _verticalDivider(borderColor),
                    _QuickActionItem(
                      label: 'Dompet',
                      isDarkMode: isDarkMode,
                      iconWidget: const CityCourierCustomIcon(
                        CourierIconKind.receiptHistory,
                        size: 28,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DriverEarningsScreen(),
                          ),
                        ).then((_) => _loadWallet());
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _verticalDivider(Color borderColor) {
    return VerticalDivider(
      width: 1,
      thickness: 1,
      indent: 6,
      endIndent: 6,
      color: isDarkMode
          ? Colors.white.withValues(alpha: 0.08)
          : borderColor.withValues(alpha: 0.7),
    );
  }

  Widget _buildCourierStatsStrip({
    required Color primaryColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textMain,
  }) {
    final profileStats = _profileData?['stats'];
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double cardWidth = ((screenWidth - 32 - 24) / 4).clamp(76.0, 96.0);

    final int activeOrders = _toInt(_courierStats['active_orders']);
    final int todayOrders = _toInt(_courierStats['today_orders']);
    final int deliveredOrders = _toInt(
      _courierStats['total_shipments'] ?? profileStats?['total_shipments'],
    );
    final int totalRoutes = _toInt(profileStats?['total_routes']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aktivitas Kurir',
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textMain,
                ),
              ),
              if (_isStatsLoading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: primaryColor,
                  ),
                )
              else
                IconButton(
                  onPressed: _loadAll,
                  icon: CityCourierCustomIcon(
                    CourierIconKind.refresh,
                    size: 18,
                    color: primaryColor,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          physics: const BouncingScrollPhysics(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatCard(
                iconKind: CourierIconKind.pickupBox,
                label: 'Order Aktif',
                count: activeOrders,
                cardWidth: cardWidth,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverShipmentScreen(),
                    ),
                  );
                },
              ),
              _buildStatCard(
                iconKind: CourierIconKind.confirmedOrder,
                label: 'Hari Ini',
                count: todayOrders,
                cardWidth: cardWidth,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverShipmentScreen(),
                    ),
                  );
                },
              ),
              _buildStatCard(
                iconKind: CourierIconKind.deliveredCheck,
                label: 'Terkirim',
                count: deliveredOrders,
                cardWidth: cardWidth,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverShipmentScreen(),
                    ),
                  );
                },
              ),
              _buildStatCard(
                iconKind: CourierIconKind.inTransit,
                label: 'Total Rute',
                count: totalRoutes,
                cardWidth: cardWidth,
                surfaceColor: surfaceColor,
                borderColor: borderColor,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverShipmentScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required CourierIconKind iconKind,
    required String label,
    required int count,
    required double cardWidth,
    required Color surfaceColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: cardWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDarkMode
                            ? Colors.white.withValues(alpha: 0.08)
                            : borderColor.withValues(alpha: 0.75),
                        width: 1.3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDarkMode ? 0.2 : 0.03,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: CityCourierCustomIcon(iconKind, size: 38),
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      top: -5,
                      right: -5,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: surfaceColor,
                            width: 2,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        child: Center(
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    color: isDarkMode
                        ? Colors.grey.shade300
                        : const Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCourierNavigationGrid({
    required Color surfaceColor,
    required Color borderColor,
    required Color textMain,
  }) {
    final user = _profileData?['user'] as Map<String, dynamic>?;
    final navItems = [
      {
        'icon': CourierIconKind.motorcycle,
        'label': 'Info Kendaraan',
        'key': const Key('driver_profile_vehicle_grid'),
      },
      {
        'icon': CourierIconKind.securityShield,
        'label': 'Keamanan Akun',
      },
      {
        'icon': CourierIconKind.rateApp,
        'label': 'Rating & Ulasan',
        'key': const Key('driver_profile_rating_row'),
      },
      {
        'icon': CourierIconKind.receiptHistory,
        'label': 'Riwayat Order',
      },
      {
        'icon': CourierIconKind.settingsGear,
        'label': 'Pengaturan',
      },
      {
        'icon': CourierIconKind.helpCenter,
        'label': 'Pusat Bantuan',
      },
    ];

    return Container(
      decoration: _groupedCardDecoration(surfaceColor, borderColor),
      clipBehavior: Clip.antiAlias,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: 90,
          crossAxisSpacing: 0,
          mainAxisSpacing: 0,
        ),
        itemCount: navItems.length,
        itemBuilder: (context, index) {
          final item = navItems[index];
          final label = item['label'] as String;
          return Container(
            key: item['key'] as Key?,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: index % 3 != 2
                      ? borderColor.withValues(alpha: 0.7)
                      : Colors.transparent,
                ),
                bottom: BorderSide(
                  color: index < 3
                      ? borderColor.withValues(alpha: 0.7)
                      : Colors.transparent,
                ),
              ),
            ),
            child: InkWell(
              onTap: () {
                if (label == 'Info Kendaraan') {
                  _openAccountInfo();
                } else if (label == 'Keamanan Akun') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AccountSecurityScreen(
                        initialUserData: user,
                      ),
                    ),
                  );
                } else if (label == 'Rating & Ulasan') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverReviewsScreen(),
                    ),
                  ).then((_) => _loadProfile());
                } else if (label == 'Riwayat Order') {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverShipmentScreen(),
                    ),
                  );
                } else if (label == 'Pengaturan') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverSettingsScreen(),
                    ),
                  );
                } else if (label == 'Pusat Bantuan') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DriverHelpScreen(),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CityCourierCustomIcon(
                      item['icon'] as CourierIconKind,
                      size: 34,
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.9)
                              : textMain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingsList({
    required Color surfaceColor,
    required Color borderColor,
    required Color textMain,
    required Color textMuted,
  }) {
    final courier = _profileData?['courier_details'];
    return Container(
      decoration: _groupedCardDecoration(surfaceColor, borderColor),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildListItem(
            iconKind: CourierIconKind.editProfile,
            label: 'Edit Profil & Kendaraan',
            value: _getVehicleDisplay(courier),
            borderColor: borderColor,
            textMain: textMain,
            textMuted: textMuted,
            showBorder: true,
            onTap: _openAccountInfo,
          ),
          _buildListItem(
            iconKind: CourierIconKind.language,
            label: 'Bahasa',
            value: 'Indonesia',
            borderColor: borderColor,
            textMain: textMain,
            textMuted: textMuted,
            showBorder: true,
          ),
          _buildListItem(
            iconKind: CourierIconKind.notification,
            label: 'Notifikasi',
            value: '',
            borderColor: borderColor,
            textMain: textMain,
            textMuted: textMuted,
            showBorder: true,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DriverSettingsScreen(),
                ),
              );
            },
          ),
          _buildListItem(
            iconKind: CourierIconKind.clearCache,
            label: 'Bersihkan Cache',
            value: _cacheSizeLabel,
            borderColor: borderColor,
            textMain: textMain,
            textMuted: textMuted,
            showBorder: true,
            isBusy: _isClearingCache,
            onTap: _isClearingCache ? null : _handleClearCache,
          ),
          _buildListItem(
            iconKind: CourierIconKind.website,
            label: 'Kunjungi Website',
            value: '',
            borderColor: borderColor,
            textMain: textMain,
            textMuted: textMuted,
            showBorder: false,
            onTap: () async {
              final Uri url = Uri.parse('https://www.neonflux.my.id');
              if (!await launchUrl(url, mode: LaunchMode.externalApplication) &&
                  mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tidak dapat membuka website'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  bool _hasEmptyFields() {
    final courier = _profileData?['courier_details'];
    if (courier == null) return false;
    final city = (courier['city'] ?? '').toString();
    final address = (courier['address'] ?? '').toString();
    final vehicleBrand = (courier['vehicle_brand'] ?? '').toString();
    final vehicleModel = (courier['vehicle_model'] ?? '').toString();
    return city.isEmpty ||
        address.isEmpty ||
        vehicleBrand.isEmpty ||
        vehicleModel.isEmpty;
  }

  Widget _buildCompleteProfileBanner(
    Color primaryColor,
    Color surfaceColor,
    Color textMain,
    Color textMuted,
  ) {
    return InkWell(
      onTap: _openAccountInfo,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDarkMode
              ? primaryColor.withValues(alpha: 0.14)
              : const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const CityCourierCustomIcon(
                CourierIconKind.infoBadge,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lengkapi Profil Anda',
                    style: AppTypography.titleSmall.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Isi data kota, alamat, dan kendaraan Anda',
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
            ),
            CityCourierCustomIcon(
              CourierIconKind.chevronRight,
              color: primaryColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _groupedCardDecoration(
    Color surfaceColor,
    Color borderColor,
  ) {
    return BoxDecoration(
      color: surfaceColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: isDarkMode
            ? Colors.white.withValues(alpha: 0.08)
            : borderColor.withValues(alpha: 0.7),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDarkMode ? 0.2 : 0.03),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildListItem({
    required CourierIconKind iconKind,
    required String label,
    required String value,
    required Color borderColor,
    required Color textMain,
    required Color textMuted,
    required bool showBorder,
    bool isBusy = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: showBorder
                ? Border(
                    bottom: BorderSide(
                      color: isDarkMode
                          ? Colors.white.withValues(alpha: 0.06)
                          : borderColor.withValues(alpha: 0.65),
                    ),
                  )
                : null,
          ),
          child: Row(
            children: [
              CityCourierCustomIcon(iconKind, size: 24),
              const SizedBox(width: 14),
              Text(
                label,
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: textMain,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              if (isBusy)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                CityCourierCustomIcon(
                  CourierIconKind.chevronRight,
                  color: textMuted.withValues(alpha: 0.8),
                  size: 14,
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getVehicleDisplay(Map<String, dynamic>? courier) {
    if (courier == null) return '-';
    final brand = (courier['vehicle_brand'] ?? '').toString();
    final model = (courier['vehicle_model'] ?? '').toString();
    final plate = (courier['vehicle_plate'] ?? '').toString();
    if (brand.isNotEmpty && model.isNotEmpty) return '$brand $model';
    if (brand.isNotEmpty) return brand;
    if (plate.isNotEmpty) return plate;
    return '-';
  }
}

class _QuickActionItem extends StatelessWidget {
  final String label;
  final Widget iconWidget;
  final VoidCallback onTap;
  final bool isDarkMode;

  const _QuickActionItem({
    required this.label,
    required this.iconWidget,
    required this.onTap,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 30,
                  child: Center(child: iconWidget),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode
                          ? Colors.white.withValues(alpha: 0.9)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DriverHeaderWavePainter extends CustomPainter {
  const _DriverHeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final lightWave = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final darkWave = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.18,
        size.width * 0.56,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.72,
        size.width,
        size.height * 0.34,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final path2 = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.34,
        size.height * 0.88,
        size.width * 0.68,
        size.height * 0.54,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.36,
        size.width,
        size.height * 0.56,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path1, lightWave);
    canvas.drawPath(path2, darkWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
