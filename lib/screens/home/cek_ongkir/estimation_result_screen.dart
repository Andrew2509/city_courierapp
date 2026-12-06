import 'package:flutter/material.dart';
import '../../../core/utils/auth_guard.dart';
import '../../../services/shipping/rajaongkir_matcher_service.dart';
import '../../../services/shipping/rajaongkir_service.dart';
import '../../../services/shipping/rajaongkir_parser.dart';
import '../shipping/pickup_screen.dart';

class EstimationResultScreen extends StatefulWidget {
  final String origin;
  final String originId;
  final String destination;
  final String destinationId;
  final double weight;
  final List<String> originFallbackIds;
  final List<String> destinationFallbackIds;
  final String? originProvince;
  final String? originCity;
  final String? originDistrict;
  final String? originVillage;
  final String? originFullAddress;
  final String? destinationProvince;
  final String? destinationCity;
  final String? destinationDistrict;
  final String? destinationVillage;
  final String? destinationFullAddress;

  const EstimationResultScreen({
    super.key,
    required this.origin,
    required this.originId,
    required this.destination,
    required this.destinationId,
    required this.weight,
    this.originFallbackIds = const [],
    this.destinationFallbackIds = const [],
    this.originProvince,
    this.originCity,
    this.originDistrict,
    this.originVillage,
    this.originFullAddress,
    this.destinationProvince,
    this.destinationCity,
    this.destinationDistrict,
    this.destinationVillage,
    this.destinationFullAddress,
  });

  @override
  State<EstimationResultScreen> createState() => _EstimationResultScreenState();
}

class _EstimationResultScreenState extends State<EstimationResultScreen> {
  bool get isDarkMode => Theme.of(context).brightness == Brightness.dark;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _hasEmptyResponse = false;
  int _requestSequence = 0;
  String? _errorMessage;
  List<Map<String, dynamic>> _availableServices = [];
  Map<String, dynamic>? _selectedService;

  @override
  void initState() {
    super.initState();
    _fetchShippingCosts();
  }

  List<Map<String, dynamic>> _mapParsedServices(Map<String, dynamic> response) {
    final payload = response['data'] ??
        response['results'] ??
        response['rajaongkir'];
    if (payload == null) return const [];

    final parsedServices = RajaOngkirParser.parseCouriers(payload);
    final services = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final s in parsedServices) {
      final price = s['price'] as int? ?? 0;
      if (price <= 0) continue;
      final name = (s['name'] ?? '').toString();
      final code = (s['code'] ?? '').toString();
      final serviceName = (s['service'] ?? '').toString();
      final key = '${name.toLowerCase()}_${serviceName.toUpperCase()}_$price';
      if (!seen.add(key)) continue;
      services.add({
        'courier_name': name,
        'courier_code': code.isNotEmpty && code.toLowerCase() != 'unknown'
            ? code
            : name,
        'service': serviceName,
        'description': s['description'],
        'price': price,
        'etd': s['etd'],
        'duration': s['duration'],
        'display_title': '$name - $serviceName',
      });
    }
    services.sort((a, b) => (a['price'] as int).compareTo(b['price'] as int));
    return services;
  }

  ({String? district, String? city}) _parseLabelHints(String label) {
    final parts = label
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return (district: parts.first, city: parts.last);
    }
    if (parts.length == 1) {
      return (district: parts.first, city: null);
    }
    return (district: null, city: null);
  }

  Future<({String origin, String destination})?> _resolveLiveRegionPair() async {
    final origHints = _parseLabelHints(widget.origin);
    final destHints = _parseLabelHints(widget.destination);

    final origResolved = await RajaOngkirMatcherService.resolveKomerceDistrictId(
      province: widget.originProvince,
      city: widget.originCity ?? origHints.city,
      district: widget.originDistrict ?? origHints.district,
      village: widget.originVillage,
      fullAddress: widget.originFullAddress ?? widget.origin,
    );
    final destResolved = await RajaOngkirMatcherService.resolveKomerceDistrictId(
      province: widget.destinationProvince,
      city: widget.destinationCity ?? destHints.city,
      district: widget.destinationDistrict ?? destHints.district,
      village: widget.destinationVillage,
      fullAddress: widget.destinationFullAddress ?? widget.destination,
    );

    final origId = origResolved?['district_id']?.trim() ?? '';
    final destId = destResolved?['district_id']?.trim() ?? '';
    if (origId.isEmpty || destId.isEmpty) return null;
    return (origin: origId, destination: destId);
  }

  String _friendlyErrorMessage(Map<String, dynamic> response) {
    final errorCode = (response['error_code'] ?? '').toString().toUpperCase();
    final rawMsg = (response['message'] ?? '').toString().trim();

    switch (errorCode) {
      case 'API_KEY_INVALID':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'Konfigurasi API ongkos kirim bermasalah atau API Key tidak valid.';
      case 'PROVIDER_TIMEOUT':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'Koneksi ke layanan tarif habis waktu. Silakan tekan Coba Lagi.';
      case 'RATE_LIMITED':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'Permintaan terlalu sering ke provider tarif. Tunggu sebentar lalu coba lagi.';
      case 'REGION_ID_INVALID':
      case 'REGION_NOT_FOUND':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'ID wilayah asal atau tujuan tidak dikenali oleh provider pengiriman.';
      case 'PROVIDER_DISABLED':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'Layanan perhitungan ongkos kirim otomatis sedang dinonaktifkan.';
      case 'VALIDATION_ERROR':
      case 'INVALID_WEIGHT':
        return rawMsg.isNotEmpty
            ? rawMsg
            : 'Data rute atau berat paket tidak valid untuk dihitung.';
      default:
        return rawMsg.isNotEmpty ? rawMsg : 'Gagal menghitung ongkos kirim';
    }
  }

  Future<void> _fetchShippingCosts() async {
    if (_isFetching) return;

    if (widget.weight <= 0 || widget.weight > 1000) {
      setState(() {
        _isLoading = false;
        _hasEmptyResponse = false;
        _errorMessage = widget.weight <= 0
            ? 'Berat barang harus lebih dari 0 Kg.'
            : 'Berat barang melebihi batas maksimal 1.000 Kg.';
      });
      return;
    }

    _isFetching = true;
    final int seq = ++_requestSequence;

    setState(() {
      _isLoading = true;
      _hasEmptyResponse = false;
      _errorMessage = null;
    });

    try {
      final rawGrams = (widget.weight * 1000).round();
      final int weightGrams = rawGrams < 1 ? 1 : rawGrams;

      final triedKeys = <String>{};
      final pairs = <({String origin, String destination})>[];

      void addPair(String o, String d) {
        final co = o.trim();
        final cd = d.trim();
        if (co.isEmpty || cd.isEmpty) return;
        final key = '$co->$cd';
        if (triedKeys.add(key)) {
          pairs.add((origin: co, destination: cd));
        }
      }

      addPair(widget.originId, widget.destinationId);

      final fallbackOrigin = widget.originFallbackIds.isNotEmpty
          ? widget.originFallbackIds.last.trim()
          : widget.originId.trim();
      final fallbackDest = widget.destinationFallbackIds.isNotEmpty
          ? widget.destinationFallbackIds.last.trim()
          : widget.destinationId.trim();
      if (fallbackOrigin.isNotEmpty && fallbackDest.isNotEmpty) {
        addPair(fallbackOrigin, fallbackDest);
      }

      if (pairs.isEmpty) {
        final resolved = await _resolveLiveRegionPair();
        if (resolved != null) {
          addPair(resolved.origin, resolved.destination);
        }
      }

      if (pairs.isEmpty) {
        if (!mounted || seq != _requestSequence) return;
        setState(() {
          _errorMessage =
              'ID wilayah asal atau tujuan belum tersedia. Pilih ulang lokasi di peta.';
          _hasEmptyResponse = false;
          _isLoading = false;
        });
        return;
      }

      List<Map<String, dynamic>> resolvedServices = [];
      String? lastError;
      bool stopRetryingPairs = false;
      bool receivedEmptySuccess = false;
      bool shouldTryLiveDistrictRecovery = false;

      for (final pair in pairs) {
        final response = await RajaOngkirService.calculateCost(
          origin: pair.origin,
          destination: pair.destination,
          weight: weightGrams,
          courier: 'jne:pos:tiki:sicepat:jnt',
        );

        if (!mounted || seq != _requestSequence) return;

        if (response['success'] == true) {
          final parsed = _mapParsedServices(response);
          if (parsed.isNotEmpty) {
            resolvedServices = parsed;
            break;
          }
          receivedEmptySuccess = true;
          continue;
        }

        lastError = _friendlyErrorMessage(response);
        final statusCode = response['status_code'];
        final errorCode =
            (response['error_code'] ?? '').toString().toUpperCase();

        if (errorCode == 'NO_SERVICES_AVAILABLE') {
          receivedEmptySuccess = true;
          lastError = null;
          continue;
        }

        if (statusCode == 429 ||
            statusCode == 401 ||
            errorCode == 'API_KEY_INVALID' ||
            errorCode == 'RATE_LIMITED' ||
            errorCode == 'PROVIDER_DISABLED') {
          stopRetryingPairs = true;
          break;
        }

        if (statusCode == 400 ||
            statusCode == 404 ||
            statusCode == 422 ||
            errorCode == 'REGION_ID_INVALID' ||
            errorCode == 'REGION_NOT_FOUND') {
          shouldTryLiveDistrictRecovery = true;
        }
      }

      // Pemulihan otomatis ID Kecamatan Komerce jika ID awal/lama ditolak (400/404/REGION_ID_INVALID)
      if (resolvedServices.isEmpty &&
          !stopRetryingPairs &&
          shouldTryLiveDistrictRecovery) {
        final recoveredPair = await _resolveLiveRegionPair();
        if (!mounted || seq != _requestSequence) return;

        if (recoveredPair != null &&
            triedKeys.add('${recoveredPair.origin}->${recoveredPair.destination}')) {
          final recoveryResponse = await RajaOngkirService.calculateCost(
            origin: recoveredPair.origin,
            destination: recoveredPair.destination,
            weight: weightGrams,
            courier: 'jne:pos:tiki:sicepat:jnt',
          );

          if (!mounted || seq != _requestSequence) return;

          if (recoveryResponse['success'] == true) {
            final parsed = _mapParsedServices(recoveryResponse);
            if (parsed.isNotEmpty) {
              resolvedServices = parsed;
              lastError = null;
            } else {
              receivedEmptySuccess = true;
            }
          } else {
            lastError = _friendlyErrorMessage(recoveryResponse);
          }
        }
      }

      if (!mounted || seq != _requestSequence) return;

      if (resolvedServices.isNotEmpty) {
        setState(() {
          _availableServices = resolvedServices;
          _selectedService = null;
          _errorMessage = null;
          _hasEmptyResponse = false;
          _isLoading = false;
        });
      } else if (receivedEmptySuccess && lastError == null) {
        setState(() {
          _availableServices = [];
          _selectedService = null;
          _errorMessage = null;
          _hasEmptyResponse = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _availableServices = [];
          _selectedService = null;
          _hasEmptyResponse = false;
          _errorMessage = lastError ?? 'Gagal menghitung ongkos kirim';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (!mounted || seq != _requestSequence) return;
      setState(() {
        _availableServices = [];
        _selectedService = null;
        _hasEmptyResponse = false;
        _errorMessage =
            'Terjadi kesalahan saat menghitung ongkos kirim. Silakan coba lagi.';
        _isLoading = false;
      });
    } finally {
      if (seq == _requestSequence) {
        _isFetching = false;
      }
    }
  }

  IconData _getCourierIcon(String code) {
    code = code.toLowerCase();
    if (code.contains('jne')) return Icons.local_shipping;
    if (code.contains('pos')) return Icons.local_post_office;
    if (code.contains('tiki')) return Icons.airport_shuttle;
    if (code.contains('j&t') || code.contains('jnt')) return Icons.bolt;
    if (code.contains('sicepat')) return Icons.flash_on;
    return Icons.local_shipping_outlined;
  }

  Color _getCourierColor(String code) {
    code = code.toLowerCase();
    if (code.contains('jne')) return const Color(0xFF003399);
    if (code.contains('pos')) return const Color(0xFFFF6600);
    if (code.contains('tiki')) return const Color(0xFF003399);
    if (code.contains('jnt')) return const Color(0xFFE31E24);
    if (code.contains('sicepat')) return const Color(0xFFED1C24);
    return const Color(0xFFEC5B13);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFEC5B13);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.chevron_left, color: Colors.white, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Hasil Estimasi',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildRouteSummary(isDarkMode),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 12),
                            Text(
                              'Menghitung estimasi ongkos kirim...',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : _errorMessage != null
                        ? _buildErrorState()
                        : _hasEmptyResponse || _availableServices.isEmpty
                            ? _buildEmptyState()
                            : _buildServiceList(),
              ),
            ],
          ),
          if (_selectedService != null) _buildBottomBar(primaryColor),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchShippingCosts,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sentiment_dissatisfied, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Tidak ada layanan pengiriman tersedia\nuntuk rute ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchShippingCosts,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceList() {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        _selectedService != null ? 100 : 16,
      ),
      itemCount: _availableServices.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final service = _availableServices[index];
        return _buildServiceOption(service);
      },
    );
  }

  Widget _buildRouteSummary(bool isDarkMode) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        ),
        boxShadow: [
          if (!isDarkMode)
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RUTE PENGIRIMAN',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text(
                        widget.origin,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.east, size: 14, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        widget.destination,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 30,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'BERAT',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.weight.toStringAsFixed(1)} Kg',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFEC5B13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceOption(Map<String, dynamic> service) {
    final bool isSelected = _selectedService == service;
    final String courierCode = service['courier_code'];
    final Color iconColor = _getCourierColor(courierCode);
    const primaryColor = Color(0xFFEC5B13);

    return GestureDetector(
      onTap: () => setState(() => _selectedService = service),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDarkMode
                  ? primaryColor.withOpacity(0.05)
                  : const Color(0xFFFFF7ED))
              : (isDarkMode ? const Color(0xFF0F172A) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : (isDarkMode
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9)),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_getCourierIcon(courierCode), color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service['display_title'],
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    service['duration'] ?? 'Estimasi tidak tersedia',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Rp ${service['price'].toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFEC5B13),
                  ),
                ),
              ],
            ),
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: const Icon(Icons.check_circle, color: Color(0xFFEC5B13), size: 18),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(Color primaryColor) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        decoration: BoxDecoration(
          color: isDarkMode
              ? const Color(0xFF0F172A).withOpacity(0.9)
              : Colors.white.withOpacity(0.9),
          border: Border(
            top: BorderSide(
              color: isDarkMode
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFF1F5F9)),
          ),
        ),
        child: ElevatedButton(
          onPressed: () {
            AuthGuard.runWithAuth(
              context,
              onAuthenticated: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PickupScreen(
                      initialVehicle: widget.weight > 15 ? 'mobil' : 'motor',
                    ),
                  ),
                );
              },
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
            shadowColor: primaryColor.withOpacity(0.3),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Pesan Sekarang',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
