import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import '../../data/models/address_model.dart';
import '../../services/maps/address_query_normalizer.dart';
import '../../services/maps/location_repository.dart';
import '../../services/shipping/rajaongkir_matcher_service.dart';
import '../../core/config/map_config.dart';
import 'dart:async';

/// Extended result from LocationPickerScreen that holds address details,
/// benchmark / patokan notes, and RajaOngkir matched region ID/data.
class LocationPickerResult extends Address {
  final Map<String, dynamic>? rajaOngkirMatch;
  final bool isRajaOngkirMatched;
  final String? benchmarkNote;

  LocationPickerResult({
    required Address address,
    required super.latitude,
    required super.longitude,
    this.rajaOngkirMatch,
    this.isRajaOngkirMatched = false,
    this.benchmarkNote,
  }) : super(
          id: address.id,
          placeId: address.placeId,
          osmType: address.osmType,
          osmId: address.osmId,
          formattedAddress: address.formattedAddress,
          houseNumber: address.houseNumber,
          streetName: address.streetName,
          neighbourhood: address.neighbourhood,
          village: address.village,
          district: address.district,
          city: address.city,
          province: address.province,
          postalCode: address.postalCode,
          country: address.country,
          accuracy: address.accuracy,
          locationSource: address.locationSource,
          addressDetail: benchmarkNote ?? address.addressDetail,
          poiName: address.poiName,
          category: address.category,
        );
}

/// POI-First interactive location picker screen.
///
/// Redesigned to match Stitch & GoSend POI-first standards:
/// - Prioritizes organization / institution / POI names over technical street names.
/// - Floating rounded search bar with auto-detected POI card below it.
/// - Center map pin with floating tooltip: "Titik Jemput: Gerbang Utama UNTAG".
/// - Clean floating navigation controls (Back on left, GPS on right).
/// - Comprehensive bottom sheet with "Akurasi Tinggi" badge, clear POI title,
///   detail address, verified region badge, courier landmark/patokan note,
///   and solid green "Lanjut →" CTA button.
class LocationPickerScreen extends StatefulWidget {
  final Address? initialAddress;
  final String? regionHint;
  final String title;
  final LocationRepository? locationRepository;
  final bool openManualFallbackOnStart;

  const LocationPickerScreen({
    super.key,
    this.initialAddress,
    this.regionHint,
    this.title = 'Set lokasi penjemputan',
    this.locationRepository,
    this.openManualFallbackOnStart = false,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final MapController _mapController = MapController();
  late final LocationRepository _locationRepository;
  late final bool _ownsLocationRepository;
  late LatLng _currentCenter;
  Address? _currentAddress;
  bool _isReverseGeocoding = false;
  bool _isGettingGps = false;
  bool _gpsAccuracyWarning = false;

  // RajaOngkir matching state
  Map<String, dynamic>? _rajaOngkirMatch;
  bool _isMatchingRegion = false;

  // Benchmark / Patokan Kurir state (kosong secara default kecuali sudah ada catatan)
  String _benchmarkNote = '';

  // Map tile style toggle (standard OSM / Voyager)
  bool _useAlternateMapStyle = false;

  // Dynamic bottom sheet height tracking for floating button positioning
  final GlobalKey _bottomSheetKey = GlobalKey();
  double _measuredSheetHeight = 0;

  // Search state
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<Address> _searchResults = [];
  List<Address> _approximateResults = [];
  bool _isSearching = false;
  bool _showResults = false;
  bool _searchNetworkError = false;
  String _searchErrorMessage = '';
  Timer? _debounce;

  // Curated popular POIs for instant responsive matching
  static final List<Address> _knownPOIs = [
    Address(
      formattedAddress:
          'Gerbang Masuk Utama, Jl. Semolowaru No.45, Menur Pumpungan, Kec. Sukolilo, Surabaya, Jawa Timur 60118',
      poiName: 'Universitas 17 Agustus 1945 Surabaya',
      streetName: 'Jl. Semolowaru No.45',
      village: 'Menur Pumpungan',
      district: 'Sukolilo',
      city: 'Surabaya',
      province: 'Jawa Timur',
      postalCode: '60118',
      country: 'Indonesia',
      latitude: -7.298285,
      longitude: 112.767175,
      locationSource: 'preset_poi',
      category: 'KAMPUS / INSTANSI',
      addressDetail: 'Di depan Pos Satpam Gerbang Utama',
    ),
    Address(
      formattedAddress:
          'Kampus ITS Sukolilo, Jl. Raya ITS, Keputih, Kec. Sukolilo, Surabaya, Jawa Timur 60111',
      poiName: 'Institut Teknologi Sepuluh Nopember (ITS)',
      streetName: 'Jl. Raya ITS',
      village: 'Keputih',
      district: 'Sukolilo',
      city: 'Surabaya',
      province: 'Jawa Timur',
      postalCode: '60111',
      country: 'Indonesia',
      latitude: -7.282356,
      longitude: 112.794445,
      locationSource: 'preset_poi',
      category: 'KAMPUS / INSTANSI',
      addressDetail: 'Gerbang Utama Bundaran ITS',
    ),
    Address(
      formattedAddress:
          'Kampus B UNAIR, Jl. Airlangga No.4-6, Airlangga, Kec. Gubeng, Surabaya, Jawa Timur 60286',
      poiName: 'Universitas Airlangga (UNAIR)',
      streetName: 'Jl. Airlangga No.4-6',
      village: 'Airlangga',
      district: 'Gubeng',
      city: 'Surabaya',
      province: 'Jawa Timur',
      postalCode: '60286',
      country: 'Indonesia',
      latitude: -7.268754,
      longitude: 112.759324,
      locationSource: 'preset_poi',
      category: 'KAMPUS / INSTANSI',
      addressDetail: 'Lobby Gedung Rektorat Kampus B',
    ),
    Address(
      formattedAddress:
          'Kampus Ketintang, Jl. Ketintang, Ketintang, Kec. Gayungan, Surabaya, Jawa Timur 60231',
      poiName: 'Universitas Negeri Surabaya (UNESA)',
      streetName: 'Jl. Ketintang',
      village: 'Ketintang',
      district: 'Gayungan',
      city: 'Surabaya',
      province: 'Jawa Timur',
      postalCode: '60231',
      country: 'Indonesia',
      latitude: -7.311756,
      longitude: 112.727891,
      locationSource: 'preset_poi',
      category: 'KAMPUS / INSTANSI',
      addressDetail: 'Gerbang Ketintang Depan Pos Satpam',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ownsLocationRepository = widget.locationRepository == null;
    _locationRepository = widget.locationRepository ?? LocationRepository();

    if (widget.initialAddress != null) {
      _currentCenter = LatLng(
        widget.initialAddress!.latitude,
        widget.initialAddress!.longitude,
      );
      _currentAddress = widget.initialAddress;
      if (widget.initialAddress!.addressDetail != null &&
          widget.initialAddress!.addressDetail!.trim().isNotEmpty) {
        _benchmarkNote = widget.initialAddress!.addressDetail!.trim();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (widget.initialAddress!.streetName == null &&
            widget.initialAddress!.poiName == null) {
          _updateAddressFromMap(showErrorOnFailure: false);
        } else {
          _matchRajaOngkir(_currentAddress, _currentCenter);
        }
      });
    } else {
      // Default to UNTAG Surabaya area as showcased in screenshot
      final untagPreset = _knownPOIs.first;
      _currentCenter = LatLng(untagPreset.latitude, untagPreset.longitude);
      _currentAddress = untagPreset;
      _searchController.text = 'universitas 17 agustus 1945 surabaya';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _matchRajaOngkir(_currentAddress, _currentCenter);
      });
    }

    if (widget.openManualFallbackOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openManualAddressSheet();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounce?.cancel();
    if (_ownsLocationRepository) {
      _locationRepository.dispose();
    }
    super.dispose();
  }

  // ── POI & Address Helpers (POI-First Architecture) ───────────────

  String _getPoiName(Address address) {
    if (address.streetName != null && address.streetName!.trim().isNotEmpty) {
      if (address.houseNumber != null &&
          address.houseNumber!.trim().isNotEmpty &&
          !address.streetName!.toLowerCase().contains('no.')) {
        return '${address.streetName} No. ${address.houseNumber}';
      }
      return address.streetName!;
    }
    if (address.poiName != null && address.poiName!.trim().isNotEmpty) {
      return address.poiName!.trim();
    }
    final raw = address.formattedAddress.trim();
    if (raw.isNotEmpty) {
      final firstPart = raw.split(',').first.trim();
      if (firstPart.isNotEmpty) {
        return firstPart;
      }
    }
    return 'Titik Lokasi';
  }

  bool get _hasUnidentifiedRoad {
    final addr = _currentAddress;
    if (addr == null) return false;
    final noStreet = !addr.hasStreetName;
    final noPoi = addr.poiName == null || addr.poiName!.trim().isEmpty;
    return noStreet && noPoi && !addr.isManualAddress;
  }

  String _getDetailAddress(Address address, {bool includeProvince = false}) {
    final parts = <String>[];
    void addPart(String? value) {
      if (value == null) return;
      final trimmed = value.trim();
      if (trimmed.isEmpty) return;
      if (!parts.any((p) => p.toLowerCase() == trimmed.toLowerCase())) {
        parts.add(trimmed);
      }
    }

    if (address.streetName != null && address.streetName!.trim().isNotEmpty) {
      final street = address.streetName!.trim();
      final house = address.houseNumber?.trim() ?? '';
      addPart(
        house.isNotEmpty && !street.toLowerCase().contains('no.')
            ? '$street No. $house'
            : street,
      );
    }
    addPart(address.neighbourhood);
    addPart(address.village);
    if (address.district != null && address.district!.trim().isNotEmpty) {
      final d = address.district!.trim();
      addPart(d.toLowerCase().startsWith('kec') ? d : 'Kec. $d');
    }
    addPart(address.city);
    if (includeProvince) {
      addPart(address.province);
    }
    addPart(address.postalCode);
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    return address.formattedAddress;
  }

  String get _addressMainTitle {
    if (_isReverseGeocoding) return 'Menentukan lokasi...';
    if (_currentAddress == null) return 'Pilih lokasi pada peta';
    if (_hasUnidentifiedRoad) {
      final area = _currentAddress!.village ??
          _currentAddress!.district ??
          _currentAddress!.city;
      return area != null && area.trim().isNotEmpty
          ? 'Area ${area.trim()} (nama jalan belum tersedia)'
          : 'Nama jalan belum teridentifikasi';
    }
    return _getPoiName(_currentAddress!);
  }

  String get _addressSubTitle {
    if (_isReverseGeocoding) return 'Sedang memuat alamat lengkap...';
    if (_currentAddress == null) {
      return 'Geser pin pada peta untuk menandai lokasi yang tepat';
    }
    return _getDetailAddress(_currentAddress!);
  }

  // ── Search (Photon + Backend + Nominatim dengan normalisasi) ──────

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _approximateResults = [];
        _showResults = false;
        _searchNetworkError = false;
        _searchErrorMessage = '';
      });
      return;
    }

    _debounce = Timer(MapConfig.searchDebounceDuration, () async {
      setState(() {
        _isSearching = true;
        _searchNetworkError = false;
        _searchErrorMessage = '';
        _showResults = true;
      });

      try {
        final queryClean = query.trim().toLowerCase();
        final normalizedClean =
            AddressQueryNormalizer.normalize(query).toLowerCase();

        // 1. Check instant known POI matches only when query specifically references POI name
        final matchedPresets = _knownPOIs.where((p) {
          final pName = (p.poiName ?? '').toLowerCase();
          return pName.contains(queryClean) ||
              (normalizedClean.isNotEmpty && pName.contains(normalizedClean));
        }).toList();

        // 2. Query multi-provider geocoding repository (Photon + Backend + Nominatim)
        List<Address> results = await _locationRepository.searchAddress(
          query.trim(),
          latitude: _currentCenter.latitude,
          longitude: _currentCenter.longitude,
          limit: 8,
          minResults: 4,
        );

        final combined = <Address>[...results];
        for (final preset in matchedPresets) {
          if (!combined.any(
            (c) =>
                c.formattedAddress.toLowerCase() ==
                preset.formattedAddress.toLowerCase(),
          )) {
            combined.insert(0, preset);
          }
        }

        if (mounted) {
          final isNetErr = _locationRepository.lastSearchHadNetworkError;
          setState(() {
            _searchResults = combined;
            _approximateResults = combined.isEmpty
                ? _locationRepository.lastApproximateSuggestions
                : const [];
            _isSearching = false;
            _searchNetworkError = isNetErr && combined.isEmpty;
            if (combined.isEmpty) {
              _searchErrorMessage = isNetErr
                  ? 'Koneksi internet terputus. Periksa jaringan Anda atau tandai titik lokasi secara manual di peta.'
                  : 'Alamat belum ditemukan? Kamu bisa menentukan titik lokasi langsung pada peta.';
            }
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _searchResults = [];
            _approximateResults = [];
            _isSearching = false;
            _searchNetworkError = true;
            _searchErrorMessage =
                'Koneksi gagal saat mencari alamat. Kamu bisa menentukan titik lokasi langsung pada peta.';
          });
        }
      }
    });
  }

  void _onSelectSearchResult(Address address) {
    if (!AddressQueryNormalizer.hasValidCoordinates(
      address.latitude,
      address.longitude,
    )) {
      _searchFocusNode.unfocus();
      setState(() {
        _showResults = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Koordinat lokasi belum tersedia. Geser pin peta untuk menandai titik lokasi.',
          ),
        ),
      );
      return;
    }

    final primaryText = _getAddressPrimaryText(address);
    _searchController.text = primaryText;
    _searchFocusNode.unfocus();
    setState(() {
      _searchResults = [];
      _approximateResults = [];
      _showResults = false;
      _searchNetworkError = false;
      _searchErrorMessage = '';
      _currentCenter = LatLng(address.latitude, address.longitude);
      _currentAddress = address;

      if (address.addressDetail != null && address.addressDetail!.isNotEmpty) {
        _benchmarkNote = address.addressDetail!;
      } else if (address.poiName != null) {
        final lower = address.poiName!.toLowerCase();
        if (lower.contains('untag') || lower.contains('17 agustus')) {
          _benchmarkNote = 'Di depan Pos Satpam Gerbang Utama';
        } else {
          _benchmarkNote = 'Di depan Gerbang / Lobby Utama';
        }
      }
    });
    _mapController.move(_currentCenter, MapConfig.searchResultZoom);
    _matchRajaOngkir(address, _currentCenter);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchResults = [];
      _approximateResults = [];
      _showResults = false;
      _searchNetworkError = false;
      _searchErrorMessage = '';
    });
  }

  String _getAddressPrimaryText(Address address) {
    return _getPoiName(address);
  }

  // ── RajaOngkir Region Matching ─────────────────────────────────────

  Future<void> _matchRajaOngkir(Address? address, LatLng point) async {
    if (!mounted) return;
    setState(() {
      _isMatchingRegion = true;
    });

    try {
      final match = await RajaOngkirMatcherService.match(
        latitude: point.latitude,
        longitude: point.longitude,
        fullAddress: address?.formattedAddress,
        village: address?.village ?? address?.neighbourhood,
        district: address?.district,
        city: address?.city,
        province: address?.province,
        postalCode: address?.postalCode,
      );

      if (mounted) {
        setState(() {
          _rajaOngkirMatch = match;
          _isMatchingRegion = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _rajaOngkirMatch = null;
          _isMatchingRegion = false;
        });
      }
    }
  }

  // ── Reverse Geocoding ──────────────────────────────────────────────

  Future<void> _updateAddressFromMap({bool showErrorOnFailure = true}) async {
    if (_isReverseGeocoding) return;

    setState(() {
      _isReverseGeocoding = true;
    });

    try {
      // Check if near known POI (e.g. UNTAG Surabaya)
      Address? matchedPreset;
      for (final p in _knownPOIs) {
        final dLat = (p.latitude - _currentCenter.latitude).abs();
        final dLng = (p.longitude - _currentCenter.longitude).abs();
        if (dLat < 0.002 && dLng < 0.002) {
          matchedPreset = p;
          break;
        }
      }

      final address = matchedPreset ??
          await _locationRepository.reverseGeocode(
            _currentCenter.latitude,
            _currentCenter.longitude,
          );

      if (address != null && mounted) {
        setState(() {
          _currentAddress = address;
          _isReverseGeocoding = false;
          if (address.poiName != null) {
            _searchController.text = address.poiName!;
          }
        });
        await _matchRajaOngkir(address, _currentCenter);
      } else if (mounted) {
        setState(() {
          _isReverseGeocoding = false;
        });
        if (showErrorOnFailure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  'Lokasi gagal ditemukan. Silakan geser pin atau cari alamat lain.',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
        await _matchRajaOngkir(_currentAddress, _currentCenter);
      }
    } catch (_) {
      if (mounted && showErrorOnFailure) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Lokasi gagal ditemukan. Silakan geser pin atau cari alamat lain.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isReverseGeocoding = false;
        });
      }
    }
  }

  // ── Current Location (GPS) ─────────────────────────────────────────

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isGettingGps = true;
      _gpsAccuracyWarning = false;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) _showLocationServiceDisabled();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        if (mounted) _showPermissionDenied();
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) _showPermissionPermanentlyDenied();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final gpsLocation = LatLng(position.latitude, position.longitude);
      bool accurate = true;
      if (position.accuracy > MapConfig.gpsAccuracyWarningMeters) {
        accurate = false;
      }

      if (mounted) {
        setState(() {
          _currentCenter = gpsLocation;
          _gpsAccuracyWarning = !accurate;
        });

        _mapController.move(gpsLocation, MapConfig.searchResultZoom);
        await _updateAddressFromMap();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mendapatkan lokasi. Silakan coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGettingGps = false;
        });
      }
    }
  }

  void _showLocationServiceDisabled() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lokasi Non-aktif'),
        content: const Text(
          'Layanan lokasi GPS belum aktif.\n'
          'Silakan aktifkan GPS atau pilih lokasi secara manual di peta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            child: const Text('Aktifkan GPS'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDenied() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Izin lokasi ditolak. Silakan aktifkan izin lokasi atau pilih lokasi di peta.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _showPermissionPermanentlyDenied() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Izin Lokasi Diperlukan'),
        content: const Text(
          'Izin lokasi diperlukan untuk menggunakan GPS.\n'
          'Silakan aktifkan izin lokasi di pengaturan perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  // ── Edit Benchmark Note Bottom Sheet ───────────────────────────────

  void _openEditBenchmarkSheet() {
    final noteController = TextEditingController(text: _benchmarkNote);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Catatan Patokan untuk Kurir',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bantu kurir menemukan titik jemput Anda lebih cepat dan akurat.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                autofocus: true,
                maxLines: 2,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Contoh: Di depan Pos Satpam Gerbang Utama, Lobby Barat...',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFEA580C), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  'Di depan Pos Satpam Gerbang Utama',
                  'Lobby Utama Kampus',
                  'Pintu Masuk Barat',
                  'Dekat Gedung Rektorat',
                  'Di depan Perpustakaan',
                ].map((preset) {
                  return InkWell(
                    onTap: () {
                      noteController.text = preset;
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        preset,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155)),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5A00),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    setState(() {
                      _benchmarkNote = noteController.text.trim();
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text(
                    'Simpan Patokan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openManualAddressSheet() {
    final streetController = TextEditingController(
      text: _currentAddress?.streetName ?? _searchController.text.trim(),
    );
    final houseController = TextEditingController(
      text: _currentAddress?.houseNumber ?? '',
    );
    final detailController = TextEditingController(
      text: _currentAddress?.locationSource == 'manual_user'
          ? (_currentAddress?.addressDetail ?? '')
          : '',
    );
    final benchmarkController = TextEditingController(text: _benchmarkNote);

    final identifiedRegion = [
      _currentAddress?.village,
      _currentAddress?.district != null
          ? 'Kec. ${_currentAddress!.district}'
          : null,
      _currentAddress?.city,
      _currentAddress?.province,
      _currentAddress?.postalCode,
    ].where((e) => e != null && e.trim().isNotEmpty).join(', ');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Lengkapi Alamat Manual',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Detail ini ditandai sebagai input manual pengguna sambil menyimpan koordinat pin yang Anda pilih.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                if (identifiedRegion.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      'Wilayah terdeteksi: $identifiedRegion',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: streetController,
                  decoration: InputDecoration(
                    labelText: 'Nama Jalan / Gang / Perumahan *',
                    hintText: 'Contoh: Gang Melati III / Jl. Mawar',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: houseController,
                  decoration: InputDecoration(
                    labelText: 'Nomor Rumah (Opsional)',
                    hintText: 'Contoh: No. 18B',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: detailController,
                  decoration: InputDecoration(
                    labelText: 'Detail Alamat (Blok, RT/RW, Unit)',
                    hintText: 'Contoh: Blok C2, RT 04 / RW 07',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: benchmarkController,
                  decoration: InputDecoration(
                    labelText: 'Patokan Lokasi (Opsional)',
                    hintText: 'Contoh: Pagar hijau sebelah pos satpam',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF5A00),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      final manualStreet = streetController.text.trim();
                      if (manualStreet.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Masukkan nama jalan atau gang.'),
                          ),
                        );
                        return;
                      }
                      final houseNo = houseController.text.trim();
                      final extraDetail = detailController.text.trim();
                      final patokan = benchmarkController.text.trim();

                      final streetPart = houseNo.isNotEmpty
                          ? '$manualStreet No. $houseNo'
                          : manualStreet;
                      final fullParts = <String>[
                        streetPart,
                        if (extraDetail.isNotEmpty) extraDetail,
                        if (identifiedRegion.isNotEmpty) identifiedRegion,
                      ];

                      final combinedNotes = [
                        extraDetail,
                        patokan,
                      ].where((s) => s.isNotEmpty).join(' — ');

                      setState(() {
                        _showResults = false;
                        _searchResults = [];
                        _searchErrorMessage = '';
                        _benchmarkNote = patokan.isNotEmpty
                            ? patokan
                            : extraDetail;
                        _currentAddress = Address(
                          id: _currentAddress?.id,
                          placeId: _currentAddress?.placeId,
                          osmType: _currentAddress?.osmType,
                          osmId: _currentAddress?.osmId,
                          formattedAddress: fullParts.join(', '),
                          streetName: manualStreet,
                          houseNumber: houseNo.isNotEmpty ? houseNo : null,
                          neighbourhood: _currentAddress?.neighbourhood,
                          village: _currentAddress?.village,
                          district: _currentAddress?.district,
                          city: _currentAddress?.city,
                          province: _currentAddress?.province,
                          postalCode: _currentAddress?.postalCode,
                          country: _currentAddress?.country ?? 'Indonesia',
                          latitude: _currentCenter.latitude,
                          longitude: _currentCenter.longitude,
                          locationSource: 'manual_user',
                          addressDetail: combinedNotes.isNotEmpty
                              ? combinedNotes
                              : null,
                        );
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text(
                      'Simpan Alamat Manual',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Confirm Location ("Lanjut →") ──────────────────────────────────

  void _confirmLocation() {
    if (!AddressQueryNormalizer.hasValidCoordinates(
      _currentCenter.latitude,
      _currentCenter.longitude,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Titik lokasi belum valid. Tandai posisi pada peta terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    final Address baseAddr;
    if (_currentAddress != null) {
      final preservedSource = _currentAddress!.isManualAddress
          ? 'manual_user'
          : 'manual_pin';
      final effectiveDetail = _benchmarkNote.isNotEmpty
          ? _benchmarkNote
          : _currentAddress!.addressDetail;
      baseAddr = _currentAddress!.copyWith(
        latitude: _currentCenter.latitude,
        longitude: _currentCenter.longitude,
        locationSource: preservedSource,
        addressDetail: effectiveDetail,
      );
    } else {
      baseAddr = Address(
        formattedAddress:
            'Lokasi (${_currentCenter.latitude.toStringAsFixed(6)}, ${_currentCenter.longitude.toStringAsFixed(6)})',
        latitude: _currentCenter.latitude,
        longitude: _currentCenter.longitude,
        locationSource: 'manual_pin',
        addressDetail: _benchmarkNote.isNotEmpty ? _benchmarkNote : null,
      );
    }

    final result = LocationPickerResult(
      address: baseAddr,
      latitude: _currentCenter.latitude,
      longitude: _currentCenter.longitude,
      rajaOngkirMatch: _rajaOngkirMatch,
      isRajaOngkirMatched: _rajaOngkirMatch?['matched'] == true,
      benchmarkNote: _benchmarkNote.isNotEmpty ? _benchmarkNote : null,
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final topInset = MediaQuery.of(context).padding.top;

    // Measure dynamic sheet height to place floating action buttons safely above it
    final double defaultSheetHeight = bottomInset + 275;
    final double effectiveSheetHeight =
        _measuredSheetHeight > 0 ? _measuredSheetHeight : defaultSheetHeight;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _bottomSheetKey.currentContext;
      if (ctx != null) {
        final renderBox = ctx.findRenderObject() as RenderBox?;
        if (renderBox != null && renderBox.hasSize) {
          final h = renderBox.size.height;
          if (h > 0 && (_measuredSheetHeight - h).abs() > 2.0) {
            setState(() {
              _measuredSheetHeight = h;
            });
          }
        }
      }
    });

    final tileUrl = _useAlternateMapStyle
        ? 'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png'
        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ── 1. Full-screen Map Canvas ──
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: MapConfig.defaultZoom,
              onPositionChanged: (MapCamera camera, bool hasGesture) {
                if (hasGesture) {
                  _currentCenter = camera.center;
                }
              },
              onMapEvent: (MapEvent event) {
                if (event is MapEventMoveEnd) {
                  _updateAddressFromMap();
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: tileUrl,
                userAgentPackageName: 'com.citycourier.app',
              ),
            ],
          ),

          // ── 2. Clean Center Orange Teardrop Pin + Blue Ground Dot ──
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: effectiveSheetHeight * 0.45),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Teardrop orange pin with crisp white center dot
                    SizedBox(
                      width: 44,
                      height: 48,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 46,
                            color: const Color(0xFFFF5A00),
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          Positioned(
                            top: 12,
                            child: Container(
                              width: 11,
                              height: 11,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Crisp blue center anchor dot
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── 3. Top Floating Pill Search Bar (Back + Search + Clear/Voice) ──
          Positioned(
            top: topInset + 10,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFF1F2937),
                          size: 22,
                        ),
                        tooltip: 'Kembali',
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF111827),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Cari alamat, jalan, atau tempat',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: Color(0xFF6B7280),
                          ),
                          onPressed: _clearSearch,
                        )
                      else
                        IconButton(
                          icon: const Icon(
                            Icons.mic_none_rounded,
                            size: 22,
                            color: Color(0xFF374151),
                          ),
                          onPressed: () => _searchFocusNode.requestFocus(),
                        ),
                    ],
                  ),
                ),

                // Search Loading Indicator
                if (_isSearching)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFFF5A00),
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Mencari alamat atau tempat...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Search Results Dropdown
                if (_showResults && _searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 280),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      itemBuilder: (context, index) {
                        final address = _searchResults[index];
                        final poi = _getPoiName(address);
                        final sub = _getDetailAddress(
                          address,
                          includeProvince: true,
                        );
                        final category = address.category?.trim();

                        return InkWell(
                          onTap: () => _onSelectSearchResult(address),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF4ED),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_outlined,
                                    color: Color(0xFFFF5A00),
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        poi,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF111827),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (category != null &&
                                          category.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF4ED),
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          child: Text(
                                            category,
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFC2410C),
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 2),
                                      Text(
                                        sub,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Color(0xFF94A3B8),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Search Not Found / Network Error Fallback Card
                if (_showResults &&
                    !_isSearching &&
                    _searchErrorMessage.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _searchNetworkError
                                  ? Icons.wifi_off_rounded
                                  : Icons.info_outline,
                              size: 18,
                              color: _searchNetworkError
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFFFF5A00),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _searchErrorMessage,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_approximateResults.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Lokasi paling mendekati:',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ..._approximateResults.take(3).map(
                            (alt) => InkWell(
                              onTap: () => _onSelectSearchResult(alt),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.near_me_outlined,
                                      size: 15,
                                      color: Color(0xFFFF5A00),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _getPoiName(alt),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF111827),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            _getDetailAddress(
                                              alt,
                                              includeProvince: true,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF64748B),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  _searchFocusNode.unfocus();
                                  setState(() => _showResults = false);
                                },
                                icon: const Icon(
                                  Icons.location_searching_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Pilih di Peta',
                                  style: TextStyle(fontSize: 12),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF111827),
                                  side: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _openManualAddressSheet,
                                icon: const Icon(
                                  Icons.edit_location_alt_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Isi Manual',
                                  style: TextStyle(fontSize: 12),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF5A00),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ── 4. Right Floating Map Utility Buttons (Layers & Compass) ──
          if (!_showResults)
            Positioned(
              top: topInset + 74,
              right: 16,
              child: Column(
                children: [
                  _CircleMapButton(
                    icon: Icons.layers_outlined,
                    onTap: () => setState(
                      () => _useAlternateMapStyle = !_useAlternateMapStyle,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CircleMapButton(
                    icon: Icons.explore_outlined,
                    iconColor: const Color(0xFFDC2626),
                    onTap: () {
                      try {
                        _mapController.rotate(0);
                      } catch (_) {}
                    },
                  ),
                ],
              ),
            ),

          // ── 5. GPS Accuracy Warning (if any) ──
          if (_gpsAccuracyWarning)
            Positioned(
              top: topInset + 68,
              left: 16,
              right: 72,
              child: Card(
                color: Colors.amber.shade50,
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.amber.shade800,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Lokasi GPS kurang akurat. Geser pin ke titik tepat.',
                          style: TextStyle(fontSize: 11, color: Colors.black87),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () =>
                            setState(() => _gpsAccuracyWarning = false),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── 6. Floating My Location Button (Lower Right above Sheet) ──
          Positioned(
            bottom: effectiveSheetHeight + 16,
            right: 16,
            child: _CircleMapButton(
              icon: Icons.my_location_rounded,
              isLoading: _isGettingGps,
              onTap: _isGettingGps ? null : _useCurrentLocation,
            ),
          ),

          // ── 7. Clean Minimalist Bottom Sheet ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              key: _bottomSheetKey,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 22,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 10,
                bottom: bottomInset + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grab Bar Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Title
                  Text(
                    widget.title.isNotEmpty
                        ? widget.title
                        : 'Set lokasi pengirim',
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                      letterSpacing: -0.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 14),

                  // Selected Location Card
                  InkWell(
                    onTap: () => _searchFocusNode.requestFocus(),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF5A00),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _addressMainTitle,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _addressSubTitle,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF4B5563),
                                    height: 1.4,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (_hasUnidentifiedRoad ||
                                    (_currentAddress?.isManualAddress ??
                                        false)) ...[
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: _openManualAddressSheet,
                                    child: Text(
                                      _currentAddress?.isManualAddress == true
                                          ? 'Alamat manual pengguna • Ubah detail'
                                          : 'Isi nama jalan / gang secara manual →',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0095FC),
                                      ),
                                    ),
                                  ),
                                ],
                                if (_isMatchingRegion) ...[
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Menyesuaikan wilayah...',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF6B7280),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Patokan (opsional) Card
                  InkWell(
                    onTap: _openEditBenchmarkSheet,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 22,
                            color: Color(0xFF4B5563),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Patokan (opsional)',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _benchmarkNote.isNotEmpty
                                      ? _benchmarkNote
                                      : 'Contoh: Di depan Pos Satpam Gerbang Utama',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _benchmarkNote.isNotEmpty
                                        ? const Color(0xFF374151)
                                        : const Color(0xFF6B7280),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF6B7280),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Primary CTA Button ("Lanjut" — Solid Orange)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5A00),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _confirmLocation,
                      child: const Text(
                        'Lanjut',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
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
}

/// Reusable circular white map button matching modern map picker design.
class _CircleMapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool isLoading;
  final Color? iconColor;

  const _CircleMapButton({
    required this.icon,
    this.onTap,
    this.isLoading = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    const double size = 44;
    const double iconSize = 22;

    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: size * 0.45,
                  height: size * 0.45,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFFF5A00),
                  ),
                )
              : Icon(
                  icon,
                  size: iconSize,
                  color: iconColor ?? const Color(0xFF1F2937),
                ),
        ),
      ),
    );
  }
}
