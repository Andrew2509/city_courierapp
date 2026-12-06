import 'dart:async';
import 'dart:convert';

import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/providers/address_search_provider.dart';
import 'package:city_courierapp/screens/maps/address_search_screen.dart';
import 'package:city_courierapp/screens/maps/location_picker_screen.dart';
import 'package:city_courierapp/services/maps/address_query_normalizer.dart';
import 'package:city_courierapp/services/maps/geocoding_service.dart';
import 'package:city_courierapp/services/maps/location_repository.dart';
import 'package:city_courierapp/services/maps/nominatim_geocoding_service.dart';
import 'package:city_courierapp/services/maps/photon_geocoding_service.dart';
import 'package:city_courierapp/services/provider_availability_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _EmptyService implements GeocodingService {
  @override
  Future<Address?> getPlaceDetails(String placeId) async => null;

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async => null;

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async =>
      const [];
}

class _DelayedFakeService implements GeocodingService {
  final Future<List<Address>> Function(String query) handler;
  _DelayedFakeService(this.handler);

  @override
  Future<Address?> getPlaceDetails(String placeId) async => null;

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async => null;

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) =>
      handler(query);
}

void main() {
  setUp(() {
    ProviderAvailabilityService.testSettingsFetcher = () async => {
      'providers': {'map': true},
    };
    ProviderAvailabilityService.clearCache();
  });

  tearDown(() {
    ProviderAvailabilityService.testSettingsFetcher = null;
    ProviderAvailabilityService.clearCache();
  });

  group('Normalisasi Singkatan Kampus, RS, Bandara & 13 Kategori', () {
    test('menormalisasi singkatan kampus populer dan membuat variasi RSUD/Bandar Udara', () {
      expect(
        AddressQueryNormalizer.normalize('UNTAG Surabaya'),
        'Universitas 17 Agustus 1945 Surabaya',
      );
      expect(
        AddressQueryNormalizer.normalize('UNAIR'),
        'Universitas Airlangga',
      );
      expect(
        AddressQueryNormalizer.normalize('ITS Surabaya'),
        'Institut Teknologi Sepuluh Nopember Surabaya',
      );
      expect(
        AddressQueryNormalizer.normalize('UB Malang'),
        'Universitas Brawijaya Malang',
      );
      // Blok UB di nama perumahan tidak ikut berubah menjadi nama universitas
      expect(
        AddressQueryNormalizer.normalize('Perum. Indah Blok UB No. 4'),
        'Perumahan Indah Blok UB No. 4',
      );
      expect(
        AddressQueryNormalizer.normalize('UI Depok'),
        'Universitas Indonesia Depok',
      );
      expect(
        AddressQueryNormalizer.normalize('UGM'),
        'Universitas Gadjah Mada',
      );

      final rsVariants = AddressQueryNormalizer.buildSearchVariants(
        'Rumah Sakit Dr. Soetomo',
      );
      expect(rsVariants, contains('Rumah Sakit Dr. Soetomo'));
      expect(rsVariants, contains('RSUD Dr. Soetomo'));

      final airportVariants = AddressQueryNormalizer.buildSearchVariants(
        'Bandara Juanda',
      );
      expect(airportVariants, contains('Bandara Juanda'));
      expect(airportVariants, contains('Bandar Udara Internasional Juanda'));
      expect(airportVariants, contains('Bandar Udara Juanda'));
    });

    test('detectCategory dan detectCategoryIntent mencakup 13 kategori dan membedakan query spesifik vs generik', () {
      // Query spesifik kampus/bandara -> isGenericQuery = false
      final specificCampus = AddressQueryNormalizer.detectCategoryIntent(
        'Universitas Airlangga',
      );
      expect(specificCampus?.categoryLabel, 'KAMPUS / PENDIDIKAN');
      expect(specificCampus?.isGenericQuery, isFalse);

      final specificAirport = AddressQueryNormalizer.detectCategoryIntent(
        'Bandara Juanda',
      );
      expect(specificAirport?.categoryLabel, 'TRANSPORTASI');
      expect(specificAirport?.osmTags.first, 'aeroway:aerodrome');
      expect(specificAirport?.isGenericQuery, isFalse);

      // Query generik terdekat -> isGenericQuery = true
      final genericHospital = AddressQueryNormalizer.detectCategoryIntent(
        'rumah sakit terdekat',
      );
      expect(genericHospital?.categoryLabel, 'KESEHATAN');
      expect(genericHospital?.isGenericQuery, isTrue);

      expect(
        AddressQueryNormalizer.detectCategory('Tunjungan Plaza', 'shop mall'),
        'PERBELANJAAN & RETAIL',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Hotel Majapahit', 'tourism hotel'),
        'PERHOTELAN & PENGINAPAN',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Masjid Nasional Al-Akbar', 'place_of_worship'),
        'TEMPAT IBADAH',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Kebun Binatang Surabaya', 'tourism zoo'),
        'WISATA & REKREASI',
      );
      expect(
        AddressQueryNormalizer.detectCategory('SMA Negeri 5 Surabaya', 'amenity school'),
        'KAMPUS / PENDIDIKAN',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Balai Kota Surabaya', 'amenity townhall'),
        'PEMERINTAHAN & PUBLIK',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Restoran Sederhana', 'amenity restaurant'),
        'KULINER',
      );
      expect(
        AddressQueryNormalizer.detectCategory('Menara Bank Mandiri', 'building commercial'),
        'PERKANTORAN & BISNIS',
      );
    });
  });

  group('Multi-Provider & Cross-City Ranking Tests', () {
    test('Universitas Indonesia (Depok) tetap menang atas kampus Surabaya meski bias di Surabaya', () async {
      final mockPhoton = PhotonGeocodingService(
        client: MockClient((req) async {
          expect(req.url.queryParameters.containsKey('osm_tag'), isFalse);
          if (req.url.queryParameters.containsKey('lat')) {
            // Simulasi Photon berbias Surabaya mengembalikan kampus Surabaya
            return http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {'coordinates': [112.785, -7.266]},
                    'properties': {
                      'osm_id': 1,
                      'osm_type': 'W',
                      'osm_key': 'amenity',
                      'osm_value': 'university',
                      'name': 'Kampus C Universitas Airlangga',
                      'street': 'Jl. Mulyorejo',
                      'city': 'Surabaya',
                      'state': 'Jawa Timur',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
            );
          }
          // Panggilan tanpa bias mengembalikan UI Depok
          return http.Response(
            jsonEncode({
              'features': [
                {
                  'geometry': {'coordinates': [106.8272, -6.3606]},
                  'properties': {
                    'osm_id': 2,
                    'osm_type': 'R',
                    'osm_key': 'amenity',
                    'osm_value': 'university',
                    'name': 'Universitas Indonesia',
                    'street': 'Jalan Prof. Dr. Sudjono D Pusponegoro',
                    'city': 'Depok',
                    'state': 'Jawa Barat',
                    'country': 'Indonesia',
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final repo = LocationRepository(
        photon: mockPhoton,
        backend: _EmptyService(),
        nominatim: _EmptyService(),
      );

      final results = await repo.searchAddress(
        'Universitas Indonesia',
        latitude: -7.2575,
        longitude: 112.7521,
      );

      expect(results, isNotEmpty);
      expect(results.first.poiName, 'Universitas Indonesia');
      expect(results.first.city, 'Depok');
    });

    test('Universitas Airlangga memperkaya hasil Photon PSDKU dengan Nominatim Kampus B Surabaya', () async {
      final mockPhoton = PhotonGeocodingService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'features': [
                {
                  'geometry': {'coordinates': [112.633, -7.163]},
                  'properties': {
                    'osm_id': 10,
                    'osm_type': 'W',
                    'osm_key': 'amenity',
                    'osm_value': 'university',
                    'name': 'Universitas Airlangga Kampus Gresik',
                    'street': 'Jalan Dr Wahidin Sudiro Husodo',
                    'city': 'Gresik',
                    'state': 'Jawa Timur',
                    'country': 'Indonesia',
                  },
                },
              ],
            }),
            200,
          ),
        ),
      );

      final mockNominatim = NominatimGeocodingService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode([
              {
                'place_id': 11,
                'osm_type': 'way',
                'osm_id': 11,
                'class': 'amenity',
                'type': 'university',
                'name': 'Kampus B Universitas Airlangga',
                'lat': '-7.2722',
                'lon': '112.7586',
                'display_name':
                    'Kampus B Universitas Airlangga, Jalan Airlangga, Surabaya, Jawa Timur, Indonesia',
                'address': {
                  'university': 'Kampus B Universitas Airlangga',
                  'road': 'Jalan Airlangga',
                  'city': 'Surabaya',
                  'state': 'Jawa Timur',
                  'country': 'Indonesia',
                },
              },
            ]),
            200,
          ),
        ),
      );

      final repo = LocationRepository(
        photon: mockPhoton,
        backend: _EmptyService(),
        nominatim: mockNominatim,
      );

      final results = await repo.searchAddress(
        'UNAIR',
        latitude: -7.2575,
        longitude: 112.7521,
        minResults: 1,
      );

      expect(
        results.any((r) => (r.poiName ?? '').contains('Kampus B Universitas Airlangga')),
        isTrue,
      );
    });

    test('Rumah Sakit Dr. Soetomo menemukan RSUD Dr. Soetomo dan menyingkirkan RS salah nama dari strong match', () async {
      final mockPhoton = PhotonGeocodingService(
        client: MockClient((req) async {
          final q = (req.url.queryParameters['q'] ?? '').toLowerCase();
          if (q.contains('rsud')) {
            return http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {'coordinates': [112.7582, -7.2681]},
                    'properties': {
                      'osm_id': 20,
                      'osm_type': 'W',
                      'osm_key': 'amenity',
                      'osm_value': 'hospital',
                      'name': 'RSUD Dr. Soetomo',
                      'street': 'Jalan Dharmawangsa',
                      'city': 'Surabaya',
                      'state': 'Jawa Timur',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'features': [
                {
                  'geometry': {'coordinates': [112.729, -7.211]},
                  'properties': {
                    'osm_id': 21,
                    'osm_type': 'W',
                    'osm_key': 'amenity',
                    'osm_value': 'hospital',
                    'name': 'Rumah Sakit TNI AL Dr. Oepomo',
                    'street': 'Jalan Laksada Mohammad Nazir',
                    'city': 'Surabaya',
                    'state': 'Jawa Timur',
                    'country': 'Indonesia',
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final repo = LocationRepository(
        photon: mockPhoton,
        backend: _EmptyService(),
        nominatim: _EmptyService(),
      );

      final results = await repo.searchAddress(
        'Rumah Sakit Dr. Soetomo',
        latitude: -7.2575,
        longitude: 112.7521,
      );

      expect(results, isNotEmpty);
      expect(results.first.poiName, 'RSUD Dr. Soetomo');
    });

    test('Bandara Juanda tidak terkirim osm_tag bus_station dan menempatkan Bandar Udara di atas ATM', () async {
      final sentTags = <String?>[];
      final mockPhoton = PhotonGeocodingService(
        client: MockClient((req) async {
          sentTags.add(req.url.queryParameters['osm_tag']);
          final q = (req.url.queryParameters['q'] ?? '').toLowerCase();
          if (q.contains('bandar udara internasional')) {
            return http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {'coordinates': [112.7869, -7.3798]},
                    'properties': {
                      'osm_id': 31,
                      'osm_type': 'W',
                      'osm_key': 'aeroway',
                      'osm_value': 'aerodrome',
                      'name': 'Bandar Udara Internasional Juanda',
                      'street': 'Jalan Insinyur Haji Juanda',
                      'city': 'Sidoarjo',
                      'state': 'Jawa Timur',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'features': [
                {
                  'geometry': {'coordinates': [112.787, -7.378]},
                  'properties': {
                    'osm_id': 30,
                    'osm_type': 'N',
                    'osm_key': 'amenity',
                    'osm_value': 'atm',
                    'name': 'ATM BNI BANDARA JUANDA DOMESTIK',
                    'street': 'Jalan Bypass Juanda',
                    'city': 'Sidoarjo',
                    'state': 'Jawa Timur',
                    'country': 'Indonesia',
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final repo = LocationRepository(
        photon: mockPhoton,
        backend: _EmptyService(),
        nominatim: _EmptyService(),
      );

      final results = await repo.searchAddress(
        'Bandara Juanda',
        latitude: -7.2575,
        longitude: 112.7521,
      );

      expect(sentTags.every((tag) => tag == null), isTrue);
      expect(results, isNotEmpty);
      expect(results.first.poiName, 'Bandar Udara Internasional Juanda');
    });
  });

  group('UI POI-First Title, Stale Guard & Map Selection', () {
    testWidgets(
      'AddressSearchScreen menampilkan nama kampus di judul utama meski ada nama jalan',
      (tester) async {
        final mockPhoton = PhotonGeocodingService(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {'coordinates': [112.767175, -7.298285]},
                    'properties': {
                      'osm_id': 41,
                      'osm_type': 'W',
                      'osm_key': 'amenity',
                      'osm_value': 'university',
                      'name': 'Universitas 17 Agustus 1945 Surabaya',
                      'street': 'Jalan Semolowaru',
                      'housenumber': '45',
                      'district': 'Sukolilo',
                      'city': 'Surabaya',
                      'state': 'Jawa Timur',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
            ),
          ),
        );

        final repo = LocationRepository(
          photon: mockPhoton,
          backend: _EmptyService(),
          nominatim: _EmptyService(),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => AddressSearchProvider(locationRepository: repo),
            child: const MaterialApp(home: AddressSearchScreen()),
          ),
        );

        await tester.enterText(find.byType(TextField), 'UNTAG Surabaya');
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(
          find.text('Universitas 17 Agustus 1945 Surabaya'),
          findsOneWidget,
        );
        expect(find.text('KAMPUS / PENDIDIKAN'), findsOneWidget);
        expect(find.textContaining('Jalan Semolowaru No. 45'), findsOneWidget);
        expect(find.text('-7.29828, 112.76717'), findsOneWidget);
      },
    );

    testWidgets(
      'LocationPickerScreen menampilkan nama kampus sebagai judul hasil & bottom sheet dan memilih titik peta',
      (tester) async {
        final mockPhoton = PhotonGeocodingService(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {'coordinates': [112.794445, -7.282356]},
                    'properties': {
                      'osm_id': 51,
                      'osm_type': 'W',
                      'osm_key': 'amenity',
                      'osm_value': 'university',
                      'name': 'Institut Teknologi Sepuluh Nopember',
                      'street': 'Jalan Raya ITS',
                      'locality': 'Keputih',
                      'district': 'Sukolilo',
                      'city': 'Surabaya',
                      'state': 'Jawa Timur',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
            ),
          ),
        );

        final repo = LocationRepository(
          photon: mockPhoton,
          backend: _EmptyService(),
          nominatim: _EmptyService(),
        );

        LocationPickerResult? picked;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  picked = await Navigator.push<LocationPickerResult>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LocationPickerScreen(
                        initialAddress: Address(
                          formattedAddress: 'Surabaya, Jawa Timur',
                          streetName: 'Jalan Pahlawan',
                          city: 'Surabaya',
                          latitude: -7.2575,
                          longitude: 112.7521,
                          locationSource: 'provider',
                        ),
                        locationRepository: repo,
                      ),
                    ),
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.enterText(find.byType(TextField).first, 'ITS Surabaya');
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(
          find.text('Institut Teknologi Sepuluh Nopember'),
          findsOneWidget,
        );
        await tester.tap(find.text('Institut Teknologi Sepuluh Nopember'));
        await tester.pumpAndSettle();

        // Bottom sheet dan kolom pencarian sama-sama menampilkan nama kampus (bukan hanya Jalan Raya ITS)
        expect(
          find.text('Institut Teknologi Sepuluh Nopember'),
          findsNWidgets(2),
        );

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(picked, isNotNull);
        expect(picked!.poiName, 'Institut Teknologi Sepuluh Nopember');
        expect(picked!.latitude, closeTo(-7.282356, 0.0001));
        expect(picked!.longitude, closeTo(112.794445, 0.0001));
      },
    );

    test('AddressSearchProvider mengabaikan hasil request lama ketika query sudah berubah', () async {
      final firstCompleter = Completer<List<Address>>();
      final secondCompleter = Completer<List<Address>>();
      int calls = 0;

      final repo = LocationRepository(
        photon: _DelayedFakeService((q) {
          calls++;
          return calls == 1 ? firstCompleter.future : secondCompleter.future;
        }),
        backend: _EmptyService(),
        nominatim: _EmptyService(),
      );

      final provider = AddressSearchProvider(locationRepository: repo);

      provider.searchAddress('Universitas Lama');
      await Future.delayed(const Duration(milliseconds: 450));
      provider.searchAddress('Universitas Baru');
      await Future.delayed(const Duration(milliseconds: 450));

      secondCompleter.complete([
        Address(
          formattedAddress: 'Universitas Baru, Surabaya',
          poiName: 'Universitas Baru',
          city: 'Surabaya',
          latitude: -7.26,
          longitude: 112.75,
          locationSource: 'provider',
        ),
      ]);
      await Future.delayed(const Duration(milliseconds: 20));
      expect(provider.searchResults.first.poiName, 'Universitas Baru');

      // Request lama selesai belakangan -> TIDAK boleh menimpa hasil terbaru
      firstCompleter.complete([
        Address(
          formattedAddress: 'Universitas Lama, Surabaya',
          poiName: 'Universitas Lama',
          city: 'Surabaya',
          latitude: -7.25,
          longitude: 112.74,
          locationSource: 'provider',
        ),
      ]);
      await Future.delayed(const Duration(milliseconds: 20));

      expect(provider.searchResults.length, 1);
      expect(provider.searchResults.first.poiName, 'Universitas Baru');
      provider.dispose();
    });
  });
}
