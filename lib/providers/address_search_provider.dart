import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/config/map_config.dart';
import '../data/models/address_model.dart';
import '../services/maps/location_repository.dart';

class AddressSearchProvider extends ChangeNotifier {
  final LocationRepository _locationRepository;

  AddressSearchProvider({LocationRepository? locationRepository})
      : _locationRepository = locationRepository ?? LocationRepository();

  List<Address> _searchResults = [];
  List<Address> get searchResults => _searchResults;

  List<Address> _approximateResults = [];
  List<Address> get approximateResults => _approximateResults;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isNetworkError = false;
  bool get isNetworkError => _isNetworkError;

  Timer? _debounce;
  String _currentQuery = '';
  double? _lastLatitude;
  double? _lastLongitude;
  int _searchSequence = 0;

  void searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    bool forceUpdate = false,
  }) {
    final trimmed = query.trim();
    if (trimmed == _currentQuery &&
        latitude == _lastLatitude &&
        longitude == _lastLongitude &&
        !forceUpdate) {
      return;
    }
    _currentQuery = trimmed;
    _lastLatitude = latitude;
    _lastLongitude = longitude;

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    final seq = ++_searchSequence;

    if (trimmed.length < MapConfig.minSearchCharacters) {
      _searchResults = [];
      _approximateResults = [];
      _errorMessage = null;
      _isNetworkError = false;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _debounce = Timer(MapConfig.searchDebounceDuration, () async {
      if (seq != _searchSequence) return;
      _isLoading = true;
      _errorMessage = null;
      _isNetworkError = false;
      notifyListeners();

      try {
        final results = await _locationRepository.searchAddress(
          trimmed,
          latitude: latitude,
          longitude: longitude,
          limit: 8,
          minResults: 3,
        );
        if (seq != _searchSequence) return;

        _searchResults = results;
        _approximateResults = _searchResults.isEmpty
            ? _locationRepository.lastApproximateSuggestions
            : const [];
        _isNetworkError = _locationRepository.lastSearchHadNetworkError;

        if (_isNetworkError && _searchResults.isEmpty) {
          _errorMessage =
              'Koneksi internet terputus. Periksa jaringan Anda lalu coba lagi.';
        } else if (_searchResults.isEmpty) {
          _errorMessage = _approximateResults.isNotEmpty
              ? 'Lokasi persis belum ditemukan. Lihat alternatif terdekat atau tentukan titik pada peta.'
              : 'Alamat belum ditemukan? Kamu bisa menentukan titik lokasi langsung pada peta.';
        }
      } catch (e) {
        if (seq != _searchSequence) return;
        _searchResults = [];
        _approximateResults = [];
        _isNetworkError = true;
        _errorMessage =
            'Koneksi gagal saat mencari alamat. Periksa internet Anda atau pilih lokasi di peta.';
      } finally {
        if (seq == _searchSequence) {
          _isLoading = false;
          notifyListeners();
        }
      }
    });
  }

  void clearSearch() {
    _debounce?.cancel();
    _searchSequence++;
    _currentQuery = '';
    _searchResults = [];
    _approximateResults = [];
    _errorMessage = null;
    _isNetworkError = false;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
