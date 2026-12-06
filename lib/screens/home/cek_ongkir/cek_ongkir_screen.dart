import 'package:flutter/material.dart';
import '../../../data/models/address_model.dart';
import '../../../services/shipping/rajaongkir_matcher_service.dart';
import '../../maps/location_picker_screen.dart';
import 'estimation_result_screen.dart';

class CekOngkirScreen extends StatefulWidget {
  final Future<LocationPickerResult?> Function(
    bool isSender,
    Address? initialAddress,
  )? onPickLocation;

  const CekOngkirScreen({
    super.key,
    this.onPickLocation,
  });

  @override
  State<CekOngkirScreen> createState() => _CekOngkirScreenState();
}

class _CekOngkirScreenState extends State<CekOngkirScreen> {
  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();

  String? _senderLoc;
  String? _senderSubLoc;
  String? _receiverLoc;
  String? _receiverSubLoc;
  String? _senderId;
  String? _receiverId;
  Address? _senderAddress;
  Address? _receiverAddress;
  Map<String, dynamic>? _senderMatch;
  Map<String, dynamic>? _receiverMatch;
  List<String> _senderFallbackIds = [];
  List<String> _receiverFallbackIds = [];
  bool _resolvingSender = false;
  bool _resolvingReceiver = false;

  double _volumeWeight = 0.0;

  double _parseDecimal(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0.0;
  }

  List<String> _extractCandidateIds(Map<String, dynamic> result) {
    final candidates = <String>[];
    for (final key in const [
      'rajaongkir_district_id',
      'district_id',
      'rajaongkir_region_id',
      'rajaongkir_subdistrict_id',
      'kecamatan_id',
      'subdistrict_id',
      'kelurahan_id',
      'rajaongkir_city_id',
      'kabupaten_id',
      'city_id',
    ]) {
      final val = result[key]?.toString().trim() ?? '';
      if (val.isNotEmpty && val != 'null' && val != '0' && !candidates.contains(val)) {
        candidates.add(val);
      }
    }
    return candidates;
  }

  String _formatRegionLabel(
    LocationPickerResult picked,
    Map<String, dynamic>? match,
  ) {
    final district = (match?['district_name'] ??
            match?['kecamatan_name'] ??
            picked.district ??
            '')
        .toString()
        .trim();
    final city = (match?['city_name'] ??
            match?['kabupaten_name'] ??
            picked.city ??
            '')
        .toString()
        .trim();

    if (district.isNotEmpty && city.isNotEmpty && district != city) {
      return '$district, $city';
    }
    if (district.isNotEmpty) return district;
    if (city.isNotEmpty) return city;
    final formatted = picked.formattedAddress.trim();
    return formatted.isNotEmpty ? formatted : 'Lokasi Peta';
  }

  Future<void> _pickLocationFromMap({required bool isSender}) async {
    final initial = isSender ? _senderAddress : _receiverAddress;
    final LocationPickerResult? picked;
    if (widget.onPickLocation != null) {
      picked = await widget.onPickLocation!(isSender, initial);
    } else {
      picked = await Navigator.push<LocationPickerResult>(
        context,
        MaterialPageRoute(
          builder: (context) => LocationPickerScreen(
            initialAddress: initial,
            title: isSender ? 'Pilih Lokasi Pengirim' : 'Pilih Lokasi Penerima',
            mapOnly: true,
          ),
        ),
      );
    }

    if (!mounted || picked == null) return;

    Map<String, dynamic>? match = picked.rajaOngkirMatch;
    List<String> candidates =
        match != null ? _extractCandidateIds(match) : <String>[];

    if (candidates.isEmpty) {
      setState(() {
        if (isSender) {
          _resolvingSender = true;
        } else {
          _resolvingReceiver = true;
        }
      });
      try {
        final resolved = await RajaOngkirMatcherService.match(
          latitude: picked.latitude,
          longitude: picked.longitude,
          fullAddress: picked.formattedAddress,
          village: picked.village,
          district: picked.district,
          city: picked.city,
          province: picked.province,
          postalCode: picked.postalCode,
        );
        if (resolved['matched'] == true) {
          match = resolved;
          candidates = _extractCandidateIds(resolved);
        }
      } catch (_) {
        // Handled cleanly below when candidates remain empty
      }
    }

    if (!mounted) return;

    final regionLabel = _formatRegionLabel(picked, match);
    final mapDetail = (picked.poiName?.trim().isNotEmpty == true)
        ? '${picked.poiName!.trim()} • ${picked.formattedAddress}'
        : picked.formattedAddress;

    setState(() {
      if (isSender) {
        _resolvingSender = false;
        _senderAddress = picked;
        _senderMatch = match;
        _senderLoc = regionLabel;
        _senderSubLoc = mapDetail;
        _senderId = candidates.isNotEmpty ? candidates.first : '';
        _senderFallbackIds =
            candidates.length > 1 ? candidates.sublist(1) : [];
      } else {
        _resolvingReceiver = false;
        _receiverAddress = picked;
        _receiverMatch = match;
        _receiverLoc = regionLabel;
        _receiverSubLoc = mapDetail;
        _receiverId = candidates.isNotEmpty ? candidates.first : '';
        _receiverFallbackIds =
            candidates.length > 1 ? candidates.sublist(1) : [];
      }
    });

    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wilayah RajaOngkir belum terdeteksi pada titik ini. Silakan geser pin pada peta.',
          ),
          backgroundColor: Color(0xFFD97706),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _lengthController.addListener(_calculateVolumeWeight);
    _widthController.addListener(_calculateVolumeWeight);
    _heightController.addListener(_calculateVolumeWeight);
  }

  void _calculateVolumeWeight() {
    final double l = _parseDecimal(_lengthController.text);
    final double w = _parseDecimal(_widthController.text);
    final double h = _parseDecimal(_heightController.text);

    setState(() {
      _volumeWeight = (l > 0 && w > 0 && h > 0) ? (l * w * h) / 6000 : 0.0;
    });
  }

  @override
  void dispose() {
    _weightController.dispose();
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFEC5B13);
    final secondaryColor = const Color(0xFFEC5B13);
    final bgLight = const Color(0xFFF9FAFB);

    return Scaffold(
        backgroundColor: isDarkMode ? const Color(0xFF0F172A) : bgLight,
        body: Stack(
          children: [
            Column(
              children: [
                _buildHeader(context, secondaryColor, primaryColor),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 40),
                    child: Transform.translate(
                      offset: const Offset(0, -16),
                      child: _buildMainCard(primaryColor),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
  }

  Widget _buildHeader(BuildContext context, Color secondaryColor, Color primaryColor) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        bottom: 32,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [secondaryColor, primaryColor],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.chevron_left, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Cek Ongkir',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainCard(Color primaryColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          if (!isDarkMode)
            BoxShadow(
              color: Colors.grey.shade200.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
        ],
        border: Border.all(
          color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFF8FAFC),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLocationInput(
            label: 'Lokasi Pengirim',
            placeholder: _senderLoc ?? 'Pilih lokasi asal di peta',
            subDetail: _senderSubLoc,
            isMatched: (_senderId ?? '').isNotEmpty,
            isLoading: _resolvingSender,
            icon: Icons.location_on_outlined,
            onTap: () => _pickLocationFromMap(isSender: true),
          ),
          const SizedBox(height: 16),
          _buildLocationInput(
            label: 'Lokasi Penerima',
            placeholder: _receiverLoc ?? 'Pilih lokasi tujuan di peta',
            subDetail: _receiverSubLoc,
            isMatched: (_receiverId ?? '').isNotEmpty,
            isLoading: _resolvingReceiver,
            icon: Icons.my_location_outlined,
            onTap: () => _pickLocationFromMap(isSender: false),
          ),
          const SizedBox(height: 16),
          _buildLabel('Berat Barang (Kg)'),
          const SizedBox(height: 6),
          _buildNumberInput(
            controller: _weightController,
            placeholder: '0.00',
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabel('Dimensi Barang (Cm)'),
              const Text(
                'P × L × T',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.2,
            ),
            children: [
              _buildNumberInput(controller: _lengthController, placeholder: 'P', textAlign: TextAlign.center),
              _buildNumberInput(controller: _widthController, placeholder: 'L', textAlign: TextAlign.center),
              _buildNumberInput(controller: _heightController, placeholder: 'T', textAlign: TextAlign.center),
            ],
          ),
          const SizedBox(height: 16),
          _buildVolumeWeightDisplay(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (_senderLoc == null || _receiverLoc == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih lokasi pengirim dan penerima terlebih dahulu.'),
                    ),
                  );
                  return;
                }
                if (_senderId?.isEmpty ?? true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'ID wilayah asal belum terdeteksi. Pilih ulang lokasi pengirim pada peta.',
                      ),
                    ),
                  );
                  return;
                }
                if (_receiverId?.isEmpty ?? true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'ID wilayah tujuan belum terdeteksi. Pilih ulang lokasi penerima pada peta.',
                      ),
                    ),
                  );
                  return;
                }

                final double weight = _parseDecimal(_weightController.text);
                if (weight < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Berat barang tidak boleh bernilai negatif.'),
                    ),
                  );
                  return;
                }

                final double finalWeight =
                    weight > _volumeWeight ? weight : _volumeWeight;

                if (finalWeight <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Masukkan berat barang (Kg) atau dimensi terlebih dahulu.'),
                    ),
                  );
                  return;
                }
                if (finalWeight > 1000) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Berat barang maksimal 1.000 Kg per pengiriman.'),
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EstimationResultScreen(
                      origin: _senderLoc!,
                      originId: _senderId!,
                      destination: _receiverLoc!,
                      destinationId: _receiverId!,
                      weight: finalWeight,
                      originFallbackIds: _senderFallbackIds,
                      destinationFallbackIds: _receiverFallbackIds,
                      originProvince: _senderMatch?['province_name']?.toString() ??
                          _senderAddress?.province,
                      originCity: _senderMatch?['city_name']?.toString() ??
                          _senderAddress?.city,
                      originDistrict: _senderMatch?['district_name']?.toString() ??
                          _senderAddress?.district,
                      originVillage: _senderMatch?['village']?.toString() ??
                          _senderAddress?.village,
                      originFullAddress: _senderAddress?.formattedAddress,
                      destinationProvince:
                          _receiverMatch?['province_name']?.toString() ??
                              _receiverAddress?.province,
                      destinationCity:
                          _receiverMatch?['city_name']?.toString() ??
                              _receiverAddress?.city,
                      destinationDistrict:
                          _receiverMatch?['district_name']?.toString() ??
                              _receiverAddress?.district,
                      destinationVillage:
                          _receiverMatch?['village']?.toString() ??
                              _receiverAddress?.village,
                      destinationFullAddress: _receiverAddress?.formattedAddress,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
              child: const Text(
                'Cek Ongkir',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isDarkMode ? Colors.grey.shade400 : Colors.grey.shade500,
        ),
      ),
    );
  }

  Widget _buildLocationInput({
    required String label,
    required String placeholder,
    String? subDetail,
    bool isMatched = false,
    bool isLoading = false,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isPlaceholder =
        placeholder == 'Pilih lokasi asal di peta' ||
        placeholder == 'Pilih lokasi tujuan di peta';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 6),
        InkWell(
          onTap: isLoading ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? const Color(0xFF1E293B).withValues(alpha: 0.5)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isMatched
                    ? const Color(0xFF16A34A).withValues(alpha: 0.45)
                    : (isDarkMode
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9)),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isMatched
                      ? const Color(0xFFEC5B13)
                      : Colors.grey.shade400,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        placeholder,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isPlaceholder
                              ? FontWeight.normal
                              : FontWeight.w600,
                          color: isPlaceholder
                              ? Colors.grey.shade400
                              : (isDarkMode ? Colors.white : Colors.black87),
                        ),
                      ),
                      if (subDetail != null && subDetail.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subDetail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDarkMode
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFEC5B13),
                    ),
                  )
                else
                  const Icon(Icons.map_outlined, size: 18, color: Color(0xFFEC5B13)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberInput({
    required TextEditingController controller,
    required String placeholder,
    TextAlign textAlign = TextAlign.start,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: textAlign,
      style: TextStyle(
        fontSize: 14,
        color: isDarkMode ? Colors.white : Colors.black87,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: TextStyle(color: Colors.grey.shade300, fontSize: 13),
        filled: true,
        fillColor: isDarkMode ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEC5B13)),
        ),
      ),
    );
  }

  Widget _buildVolumeWeightDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B).withValues(alpha: 0.3) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDarkMode ? const Color(0xFF334155) : Colors.grey.shade200,
          style: BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.calculate_outlined, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          const Text(
            'Total Berat Volume:',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const Spacer(),
          Text(
            '${_volumeWeight.toStringAsFixed(2)} Kg',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.grey.shade200 : const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}
