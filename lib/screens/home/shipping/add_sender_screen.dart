import 'package:flutter/material.dart';
import 'package:city_courierapp/screens/home/shipping/select_region_screen.dart';
import 'package:city_courierapp/services/address_service.dart';
import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/screens/maps/location_picker_screen.dart';
import 'package:city_courierapp/services/maps/location_repository.dart';
import 'package:city_courierapp/services/maps/nominatim_geocoding_service.dart';
import 'package:city_courierapp/core/utils/address_region.dart';

class AddSenderScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String pickerTitle;
  final bool isReceiver;

  const AddSenderScreen({
    super.key,
    this.title = 'Tambah Pengirim Baru',
    this.subtitle = 'Lengkapi data pengirim & alamat pengiriman',
    this.pickerTitle = 'Set lokasi pengiriman',
    this.isReceiver = false,
  });

  /// Validasi format nomor telepon Indonesia (9–15 digit, mendukung 08 / 628 / +628 / kode area).
  static bool isValidIndonesianPhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    if (RegExp(r'[a-zA-Z]').hasMatch(trimmed)) return false;
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 15) return false;
    return digits.startsWith('08') ||
        digits.startsWith('628') ||
        digits.startsWith('8') ||
        RegExp(r'^0[2-9]').hasMatch(digits);
  }

  @override
  State<AddSenderScreen> createState() => _AddSenderScreenState();
}

class _AddSenderScreenState extends State<AddSenderScreen> {
  bool isDarkMode = false;
  bool _isSaving = false;
  bool _isLoadingMap = false;
  bool _isAutoMatchedRegion = false;
  bool _showUnmatchedWarning = false;

  Map<String, dynamic>? selectedCity;
  Address? selectedAddressModel;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController postalCodeController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    postalCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFEA580C);
    final dark = Theme.of(context).brightness == Brightness.dark;
    isDarkMode = dark;
    final bgColor = dark ? const Color(0xFF0F172A) : Colors.white;
    final dividerColor =
        dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, dark),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Nama Lengkap
                    _buildInputField(
                      controller: nameController,
                      label: 'Nama Lengkap',
                      hintText: 'Masukkan nama lengkap',
                      icon: Icons.person_outline_rounded,
                      isDarkMode: dark,
                    ),
                    const SizedBox(height: 18),

                    // 2. Nomor Telepon
                    _buildInputField(
                      controller: phoneController,
                      label: 'Nomor Telepon',
                      hintText: 'Contoh: 081234567890',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      isDarkMode: dark,
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: dividerColor,
                      ),
                    ),

                    // 3. Alamat Lengkap + Pilih dari Peta
                    _buildAddressField(
                      context: context,
                      controller: addressController,
                      label: 'Alamat Lengkap',
                      hintText:
                          'Masukkan alamat lengkap\n(Nama jalan, No. Rumah, RT/RW)',
                      isDarkMode: dark,
                      primaryColor: primaryColor,
                    ),
                    const SizedBox(height: 18),

                    // 4. Wilayah
                    _buildRegionField(
                      context: context,
                      isDarkMode: dark,
                    ),
                    const SizedBox(height: 18),

                    // 5. Kode Pos (Opsional)
                    _buildInputField(
                      controller: postalCodeController,
                      label: 'Kode Pos (Opsional)',
                      hintText: 'Contoh: 60119',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.number,
                      isDarkMode: dark,
                    ),
                    const SizedBox(height: 28),

                    // 6. Tombol Simpan
                    _buildSaveButton(primaryColor),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool dark) {
    final titleColor = dark ? Colors.white : const Color(0xFF111827);
    final subtitleColor =
        dark ? Colors.grey.shade400 : const Color(0xFF4B5563);

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 20, 12),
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
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.subtitle,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 12.5,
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

  Widget _buildInputField({
    TextEditingController? controller,
    required String label,
    required String hintText,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    required bool isDarkMode,
  }) {
    final labelColor = isDarkMode ? Colors.white : const Color(0xFF111827);
    final fillColor =
        isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF6F7F9);
    final borderColor =
        isDarkMode ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE5E7EB);
    final iconColor =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF4B5563);
    final hintColor =
        isDarkMode ? Colors.grey.shade500 : const Color(0xFF6B7280);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            style: TextStyle(
              color: isDarkMode ? Colors.white : const Color(0xFF111827),
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: hintColor,
                fontSize: 13.5,
              ),
              prefixIcon: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Alamat Lengkap dengan tombol 📍 Pilih dari Peta ────────────────
  Widget _buildAddressField({
    required BuildContext context,
    TextEditingController? controller,
    required String label,
    required String hintText,
    int maxLines = 3,
    required bool isDarkMode,
    required Color primaryColor,
  }) {
    final labelColor = isDarkMode ? Colors.white : const Color(0xFF111827);
    final fillColor =
        isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF6F7F9);
    final borderColor =
        isDarkMode ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE5E7EB);
    final iconColor =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF4B5563);
    final hintColor =
        isDarkMode ? Colors.grey.shade500 : const Color(0xFF6B7280);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _openLocationPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on, size: 15, color: primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'Pilih dari Peta',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.home_outlined,
                color: iconColor,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: maxLines,
                  minLines: 2,
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : const Color(0xFF111827),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: _isLoadingMap ? 'Membuka Peta...' : hintText,
                    hintStyle: TextStyle(
                      color: hintColor,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Field Wilayah ──────────────────────────────────────────────────
  Widget _buildRegionField({
    required BuildContext context,
    required bool isDarkMode,
  }) {
    String regionTitle = '';
    if (selectedCity != null) {
      final parts = <String>[];
      final prov = selectedCity!['provinsi_name'] ??
          selectedCity!['province_name'] ??
          selectedAddressModel?.province;
      final kab = selectedCity!['kabupaten_name'] ??
          selectedCity!['city_name'] ??
          selectedAddressModel?.city;
      final kec = selectedCity!['kecamatan_name'] ??
          selectedCity!['district_name'] ??
          selectedAddressModel?.district;
      final kel = selectedCity!['kelurahan_name'] ??
          (selectedCity!['subdistrict_name'] != selectedCity!['kecamatan_name'] &&
                  selectedCity!['subdistrict_name'] !=
                      selectedCity!['district_name']
              ? selectedCity!['subdistrict_name']
              : null) ??
          selectedCity!['village'] ??
          selectedAddressModel?.village ??
          selectedAddressModel?.neighbourhood;
      final zip = selectedCity!['postal_code'] ??
          selectedCity!['zip_code'] ??
          selectedAddressModel?.postalCode;

      String cleanPart(dynamic val) {
        if (val == null) return '';
        String s = val.toString().trim();
        s = s
            .replaceAll(
              RegExp(
                r'^(provinsi|prov\.|kota\s+administrasi|kabupaten\s+administrasi|kabupaten|kab\.|kota|kecamatan|kec\.|kelurahan|kel\.|desa)\s+',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        return s;
      }

      for (final raw in [kel, kec, kab, prov, zip]) {
        final c = cleanPart(raw);
        if (c.isNotEmpty &&
            !parts.any((p) => p.toLowerCase() == c.toLowerCase())) {
          parts.add(c);
        }
      }

      regionTitle = parts.isNotEmpty
          ? parts.join(', ')
          : (selectedCity!['city_name'] ?? 'Wilayah').toString();
    }

    final labelColor = isDarkMode ? Colors.white : const Color(0xFF111827);
    final fillColor =
        isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF6F7F9);
    final borderColor =
        isDarkMode ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE5E7EB);
    final iconColor =
        isDarkMode ? Colors.grey.shade400 : const Color(0xFF4B5563);
    final hintColor =
        isDarkMode ? Colors.grey.shade500 : const Color(0xFF6B7280);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Wilayah',
            style: TextStyle(
              color: labelColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        GestureDetector(
          onTap: _openManualRegionPicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.map_outlined,
                  color: iconColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        regionTitle.isNotEmpty
                            ? regionTitle
                            : 'Pilih Kelurahan atau Kecamatan',
                        style: TextStyle(
                          color: regionTitle.isNotEmpty
                              ? (isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF111827))
                              : hintColor,
                          fontSize: 13.5,
                          fontWeight: regionTitle.isNotEmpty
                              ? FontWeight.w600
                              : FontWeight.w400,
                          height: 1.35,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (regionTitle.isNotEmpty && _isAutoMatchedRegion) ...[
                        const SizedBox(height: 2),
                        const Text(
                          'Wilayah terdeteksi otomatis dari peta',
                          style: TextStyle(
                            color: Color(0xFF16A34A),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: iconColor,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
        if (_showUnmatchedWarning && selectedCity == null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Wilayah belum dapat dicocokkan secara otomatis. Silakan pilih wilayah secara manual.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _openManualRegionPicker,
                        child: const Text(
                          'Pilih Wilayah Manual Sekarang →',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB45309),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _openManualRegionPicker() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SelectRegionScreen(),
      ),
    );
    if (result != null && result is Map<String, dynamic>) {
      setState(() {
        selectedCity = result;
        _isAutoMatchedRegion = result['is_gps_detected'] == true;
        _showUnmatchedWarning = false;
        final zip = (result['postal_code'] ?? result['zip_code'] ?? '').toString().trim();
        if (zip.isNotEmpty) {
          postalCodeController.text = zip;
        }
      });
    }
  }

  // ── Tombol Simpan ─────────────────────────────────────────────────
  Widget _buildSaveButton(Color primaryColor) {
    return GestureDetector(
      onTap: _isSaving ? null : () async {
        if (nameController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nama lengkap tidak boleh kosong')),
          );
          return;
        }

        if (phoneController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nomor telepon tidak boleh kosong')),
          );
          return;
        }

        if (!AddSenderScreen.isValidIndonesianPhone(phoneController.text)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Nomor HP tidak valid. Masukkan 9–15 digit nomor yang benar (contoh: 081234567890)',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final typedPostal = postalCodeController.text.trim();
        if (typedPostal.isNotEmpty && !RegExp(r'^\d{5}$').hasMatch(typedPostal)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kode pos harus terdiri dari 5 digit angka'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        if (addressController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Alamat lengkap tidak boleh kosong')),
          );
          return;
        }

        // Gate wilayah: Wilayah RajaOngkir harus terisi untuk kebutuhan ongkir
        if (selectedCity == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Silakan pilih wilayah terlebih dahulu (dari peta atau manual)',
              ),
            ),
          );
          await _openManualRegionPicker();
          if (!mounted || selectedCity == null) return;
        }

        setState(() => _isSaving = true);

        String fullAddress = addressController.text.replaceAll(RegExp(r',\s*$'), '').trim();

        Address? resolvedAddress = selectedAddressModel;
        if (resolvedAddress == null) {
          final repo = LocationRepository();
          var results = await _searchGeocodeSafe(repo, fullAddress.trim());
          if (results.isEmpty) {
            final region = extractRegion(fullAddress);
            if (region.isNotEmpty) {
              results = await _searchGeocodeSafe(repo, region);
            }
          }
          if (results.isNotEmpty) {
            resolvedAddress = results.first;
          }
        }

        final resolvedPostal = typedPostal.isNotEmpty
            ? typedPostal
            : (selectedCity?['postal_code'] ??
                    selectedCity?['zip_code'] ??
                    resolvedAddress?.postalCode)
                ?.toString()
                .trim();

        final body = {
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': fullAddress.trim(),
          if (resolvedAddress?.streetName != null &&
              resolvedAddress!.streetName!.trim().isNotEmpty)
            'street_name': resolvedAddress.streetName!.trim(),
          if (resolvedAddress?.houseNumber != null &&
              resolvedAddress!.houseNumber!.trim().isNotEmpty)
            'house_number': resolvedAddress.houseNumber!.trim(),
          if ((resolvedAddress?.village ?? resolvedAddress?.neighbourhood) !=
                  null &&
              (resolvedAddress?.village ?? resolvedAddress?.neighbourhood)!
                  .trim()
                  .isNotEmpty)
            'village_name':
                (resolvedAddress?.village ?? resolvedAddress?.neighbourhood)!
                    .trim(),
          if (resolvedAddress?.addressDetail != null &&
              resolvedAddress!.addressDetail!.trim().isNotEmpty)
            'notes': resolvedAddress.addressDetail!.trim(),
          if (resolvedAddress != null) ...{
            'location_source': resolvedAddress.locationSource,
            'is_manual_address': resolvedAddress.isManualAddress,
          },
          'city_id': selectedCity?['city_id'] ?? selectedCity?['kabupaten_id'] ?? selectedCity?['rajaongkir_city_id'],
          'city_name': selectedCity?['city_name'] ?? selectedCity?['kabupaten_name'],
          'province_id': selectedCity?['province_id'] ?? selectedCity?['provinsi_id'],
          'province_name': selectedCity?['province_name'] ?? selectedCity?['provinsi_name'],
          'kecamatan_id': selectedCity?['kecamatan_id'] ?? selectedCity?['subdistrict_id'],
          'kecamatan_name': selectedCity?['kecamatan_name'] ?? selectedCity?['district_name'],
          'kelurahan_name': selectedCity?['kelurahan_name'],
          'subdistrict_id': selectedCity?['subdistrict_id'] ?? selectedCity?['kecamatan_id'] ?? selectedCity?['rajaongkir_subdistrict_id'] ?? selectedCity?['rajaongkir_region_id'],
          'subdistrict_name': selectedCity?['subdistrict_name'] ?? selectedCity?['kecamatan_name'] ?? selectedCity?['kelurahan_name'],
          'latitude': resolvedAddress?.latitude,
          'longitude': resolvedAddress?.longitude,
          'postal_code': (resolvedPostal != null && resolvedPostal.isNotEmpty) ? resolvedPostal : null,
          'postal_code_verified': selectedCity?['postal_code_verified'] == true ||
              (resolvedPostal != null && resolvedPostal.isNotEmpty),
          'is_favorite': false,
        };

        final saved = await AddressService.saveAddress(body);

        if (!mounted) return;
        setState(() => _isSaving = false);

        if (saved != null) {
          final merged = <String, dynamic>{...body, ...saved};
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.isReceiver
                    ? 'Penerima dan alamat tujuan berhasil disimpan'
                    : 'Pengirim dan alamat berhasil disimpan',
              ),
              backgroundColor: const Color(0xFFEC5B13),
            ),
          );
          Navigator.pop(context, merged);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal menyimpan alamat. Coba lagi.')),
          );
        }
      },
      child: Container(
        width: double.infinity,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _isSaving
              ? primaryColor.withValues(alpha: 0.65)
              : primaryColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: _isSaving
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Menyimpan...',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              )
            : const Text(
                'Gunakan & Simpan Lokasi',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
      ),
    );
  }

  /// Buka LocationPicker untuk menandai titik lokasi di peta.
  Future<void> _openLocationPicker() async {
    if (mounted) setState(() => _isLoadingMap = true);

    try {
      Address initialAddr;
      if (selectedAddressModel != null) {
        initialAddr = selectedAddressModel!;
      } else if (selectedCity != null) {
        final parts = [
          selectedCity!['kelurahan_name'] ?? selectedCity!['subdistrict_name'],
          selectedCity!['kecamatan_name'],
          selectedCity!['kabupaten_name'] ?? selectedCity!['city_name'],
        ].where((e) => e != null && e.toString().trim().isNotEmpty).toList();

        final regionStr = parts.join(', ');
        final geoService = NominatimGeocodingService();
        final results = await geoService.searchAddress(regionStr.trim());

        if (results.isNotEmpty) {
          initialAddr = results.first;
        } else {
          initialAddr = Address(
            latitude: -7.2575, // Surabaya default
            longitude: 112.7521,
            formattedAddress: regionStr.trim(),
            locationSource: 'provider',
          );
        }
      } else {
        // Default to Surabaya/current center
        initialAddr = Address(
          latitude: -7.2575,
          longitude: 112.7521,
          formattedAddress: 'Surabaya, Jawa Timur',
          locationSource: 'provider',
        );
      }

      if (!mounted) return;

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LocationPickerScreen(
            initialAddress: initialAddr,
            title: widget.pickerTitle,
          ),
        ),
      );

      if (result != null) {
        if (result is LocationPickerResult) {
          setState(() {
            selectedAddressModel = result;
            addressController.text = result.formattedAddress;

            if (result.isRajaOngkirMatched && result.rajaOngkirMatch != null) {
              final match = result.rajaOngkirMatch!;
              _isAutoMatchedRegion = true;
              _showUnmatchedWarning = false;

              // Ambil kelurahan/desa: prioritaskan nama desa jika berbeda dari nama kecamatan
              final villageCandidate = match['village'] ??
                  (match['subdistrict_name'] != null && match['subdistrict_name'] != match['district_name']
                      ? match['subdistrict_name']
                      : null) ??
                  result.village ??
                  result.neighbourhood;

              final districtCandidate = match['district_name'] ?? match['kecamatan_name'] ?? result.district;
              final cityCandidate = match['city_name'] ?? match['kabupaten_name'] ?? result.city;
              final provinceCandidate = match['province_name'] ?? match['provinsi_name'] ?? result.province;
              final postalCodeCandidate = match['postal_code'] ?? result.postalCode ?? match['map_postal_code'];

              selectedCity = {
                'kelurahan_name': villageCandidate,
                'kecamatan_name': districtCandidate,
                'kabupaten_name': cityCandidate,
                'provinsi_name': provinceCandidate,
                'subdistrict_id': match['rajaongkir_subdistrict_id'] ?? match['rajaongkir_region_id'],
                'city_id': match['rajaongkir_city_id'] ?? match['city_id'],
                'province_id': match['province_id'],
                'subdistrict_name': villageCandidate ?? districtCandidate,
                'district_name': districtCandidate,
                'city_name': cityCandidate,
                'province_name': provinceCandidate,
                'postal_code': postalCodeCandidate,
                'postal_code_verified': match['postal_code_verified'] == true || postalCodeCandidate != null,
              };
              if (postalCodeCandidate != null &&
                  postalCodeCandidate.toString().trim().isNotEmpty) {
                postalCodeController.text =
                    postalCodeCandidate.toString().trim();
              }
            } else {
              _isAutoMatchedRegion = false;
              _showUnmatchedWarning = true;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Wilayah belum dapat dicocokkan secara otomatis. Silakan pilih wilayah secara manual.',
                  ),
                  backgroundColor: Color(0xFFD97706),
                  duration: Duration(seconds: 4),
                ),
              );
            }
          });
        } else if (result is Address) {
          setState(() {
            selectedAddressModel = result;
            addressController.text = result.formattedAddress;
            _showUnmatchedWarning = selectedCity == null;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingMap = false);
      }
    }
  }

  /// Geocode search yang aman (tak melempar) memakai LocationRepository.
  Future<List<Address>> _searchGeocodeSafe(
    LocationRepository repo,
    String query,
  ) async {
    try {
      return await repo.searchAddress(query, minResults: 1);
    } catch (_) {
      return const <Address>[];
    }
  }
}
