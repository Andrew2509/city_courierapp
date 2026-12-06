import 'dart:convert';
import 'dart:io';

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

class _EmptyBackendService implements GeocodingService {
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

class _FailingGeocodingService implements GeocodingService {
  @override
  Future<Address?> getPlaceDetails(String placeId) async =>
      throw const SocketException('No Internet');

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async =>
      throw const SocketException('No Internet');

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async =>
      throw const SocketException('No Internet');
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

  group('AddressQueryNormalizer — Skenario 1-7', () {
    test(
      'menormalisasi singkatan Indonesia Jl., Gg., Perum., Kec., Kel., menjaga nomor dan angka Romawi',
      () {
        expect(
          AddressQueryNormalizer.normalize('  jl.  Semolowaru '),
          'Jalan Semolowaru',
        );
        expect(
          AddressQueryNormalizer.normalize('gg. Melati,  Sukolilo'),
          'Gang Melati, Sukolilo',
        );
        expect(
          AddressQueryNormalizer.normalize('Jl Nginden Baru III'),
          'Jalan Nginden Baru III',
        );
        expect(
          AddressQueryNormalizer.normalize('Perum. Wisma Waru Indah'),
          'Perumahan Wisma Waru Indah',
        );
        expect(
          AddressQueryNormalizer.normalize(
            'Jl. Kanjinan I No. 12, Kec. Genteng, Surabaya',
          ),
          'Jalan Kanjinan I No. 12, Kecamatan Genteng, Surabaya',
        );

        final variants = AddressQueryNormalizer.buildSearchVariants(
          'Jl. Semolowaru No. 45, Kec. Sukolilo, Surabaya',
        );
        expect(
          variants,
          contains('Jalan Semolowaru No. 45, Kecamatan Sukolilo, Surabaya'),
        );
        expect(
          variants,
          contains('Jalan Semolowaru, Kecamatan Sukolilo, Surabaya'),
        );
        expect(variants, contains('Jalan Semolowaru, Sukolilo, Surabaya'));
      },
    );

    test(
      'menggabungkan hasil multi-provider, menghapus duplikat, dan mengurutkan kecocokan jalan + wilayah',
      () {
        final candidates = [
          Address(
            formattedAddress: 'Kec. Genteng, Surabaya, Jawa Timur',
            district: 'Genteng',
            city: 'Surabaya',
            province: 'Jawa Timur',
            latitude: -7.2600,
            longitude: 112.7400,
            locationSource: 'provider',
          ),
          Address(
            osmType: 'way',
            osmId: '501',
            formattedAddress:
                'Jalan Semolowaru, Semolowaru, Kec. Sukolilo, Surabaya, Jawa Timur, 60119',
            streetName: 'Jalan Semolowaru',
            village: 'Semolowaru',
            district: 'Sukolilo',
            city: 'Surabaya',
            province: 'Jawa Timur',
            postalCode: '60119',
            country: 'Indonesia',
            latitude: -7.2982,
            longitude: 112.7671,
            locationSource: 'provider',
          ),
          // Duplikat dengan osmType/osmId sama tetapi punya houseNumber
          Address(
            osmType: 'way',
            osmId: '501',
            formattedAddress: 'Jalan Semolowaru, Sukolilo, Surabaya',
            streetName: 'Jalan Semolowaru',
            houseNumber: '45',
            district: 'Sukolilo',
            city: 'Surabaya',
            latitude: -7.2982,
            longitude: 112.7671,
            locationSource: 'provider',
          ),
        ];

        final deduped = AddressQueryNormalizer.deduplicateAndEnrich(candidates);
        expect(deduped.length, 2);
        final mergedStreet = deduped.firstWhere((e) => e.hasStreetName);
        expect(mergedStreet.houseNumber, '45');
        expect(mergedStreet.postalCode, '60119');

        final ranked = AddressQueryNormalizer.filterAndRank(
          deduped,
          'Jl. Semolowaru, Sukolilo',
          biasLat: -7.2575,
          biasLng: 112.7521,
        );
        expect(ranked.length, 1);
        expect(ranked.first.streetName, 'Jalan Semolowaru');
      },
    );
  });

  group('LocationRepository Multi-Provider & Fallback — Skenario 1-7, 11, 12', () {
    test(
      'menggunakan fallback Nominatim untuk gang/jalan kecil saat Photon gagal atau kosong',
      () async {
        final mockPhoton = PhotonGeocodingService(
          client: MockClient((request) async => http.Response('error', 500)),
        );
        final mockNominatim = NominatimGeocodingService(
          client: MockClient((request) async {
            expect(request.url.queryParameters['q'], contains('Gang Melati'));
            expect(request.url.queryParameters['bounded'], '0');
            return http.Response(
              jsonEncode([
                {
                  'place_id': 77,
                  'osm_type': 'way',
                  'osm_id': 8899,
                  'lat': '-7.2912',
                  'lon': '112.7751',
                  'display_name':
                      'Gang Melati, Semolowaru, Sukolilo, Surabaya, Jawa Timur, 60119, Indonesia',
                  'address': {
                    'alley': 'Gang Melati',
                    'village': 'Semolowaru',
                    'municipality': 'Sukolilo',
                    'city': 'Surabaya',
                    'state': 'Jawa Timur',
                    'postcode': '60119',
                    'country': 'Indonesia',
                  },
                },
              ]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        final repo = LocationRepository(
          photon: mockPhoton,
          backend: _EmptyBackendService(),
          nominatim: mockNominatim,
        );

        final results = await repo.searchAddress(
          'Gg. Melati, Sukolilo',
          latitude: -7.2575,
          longitude: 112.7521,
          minResults: 1,
        );

        expect(results, isNotEmpty);
        expect(results.first.streetName, 'Gang Melati');
        expect(results.first.district, 'Sukolilo');
        expect(repo.lastSearchHadNetworkError, isFalse);
      },
    );

    test(
      'tetap menemukan alamat di luar kota lokasi bias pengguna (lintas kota/provinsi)',
      () async {
        final mockPhoton = PhotonGeocodingService(
          client: MockClient((request) async {
            return http.Response(
              jsonEncode({
                'features': [
                  {
                    'geometry': {
                      'coordinates': [107.6191, -6.9039],
                    },
                    'properties': {
                      'osm_id': 5001,
                      'osm_type': 'W',
                      'type': 'street',
                      'name': 'Jalan Diponegoro',
                      'locality': 'Citarum',
                      'district': 'Bandung Wetan',
                      'city': 'Bandung',
                      'state': 'Jawa Barat',
                      'postcode': '40115',
                      'country': 'Indonesia',
                    },
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        final repo = LocationRepository(
          photon: mockPhoton,
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        final results = await repo.searchAddress(
          'Jl. Diponegoro, Bandung',
          latitude: -7.2575,
          longitude: 112.7521,
        );

        expect(results.length, 1);
        expect(results.first.streetName, 'Jalan Diponegoro');
        expect(results.first.city, 'Bandung');
        expect(results.first.province, 'Jawa Barat');
      },
    );

    test(
      'reverse geocode tanpa nama jalan tidak mengarang nama jalan palsu dan memakai zoom=18',
      () async {
        Uri? reverseUri;
        final mockNominatim = NominatimGeocodingService(
          client: MockClient((request) async {
            reverseUri = request.url;
            return http.Response(
              jsonEncode({
                'place_id': 900,
                'osm_type': 'relation',
                'osm_id': 111,
                'lat': '-7.301',
                'lon': '112.789',
                'display_name': 'Keputih, Sukolilo, Surabaya, Jawa Timur',
                'address': {
                  'village': 'Keputih',
                  'municipality': 'Sukolilo',
                  'city': 'Surabaya',
                  'state': 'Jawa Timur',
                  'postcode': '60111',
                  'country': 'Indonesia',
                },
              }),
              200,
            );
          }),
        );

        final repo = LocationRepository(
          backend: _EmptyBackendService(),
          nominatim: mockNominatim,
          photon: PhotonGeocodingService(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
        );

        final addr = await repo.reverseGeocode(-7.301, 112.789);
        expect(reverseUri?.queryParameters['zoom'], '18');
        expect(addr, isNotNull);
        expect(addr!.hasStreetName, isFalse);
        expect(addr.village, 'Keputih');
        expect(addr.district, 'Sukolilo');
      },
    );

    test(
      'menandai lastSearchHadNetworkError saat seluruh provider gagal terhubung (offline)',
      () async {
        final repo = LocationRepository(
          photon: _FailingGeocodingService(),
          backend: _FailingGeocodingService(),
          nominatim: _FailingGeocodingService(),
        );

        final results = await repo.searchAddress('Jalan Semolowaru');
        expect(results, isEmpty);
        expect(repo.lastSearchHadNetworkError, isTrue);
      },
    );
  });

  group('UI Pencarian & Fallback Manual — Skenario 8-12', () {
    testWidgets(
      'AddressSearchScreen menampilkan pesan fallback saat alamat tidak ditemukan dan pesan offline saat jaringan putus',
      (tester) async {
        final emptyRepo = LocationRepository(
          photon: PhotonGeocodingService(
            client: MockClient(
              (_) async => http.Response(jsonEncode({'features': []}), 200),
            ),
          ),
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => AddressSearchProvider(locationRepository: emptyRepo),
            child: const MaterialApp(home: AddressSearchScreen()),
          ),
        );

        await tester.enterText(find.byType(TextField), 'Gang Buntu XYZ');
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Alamat belum ditemukan? Kamu bisa menentukan titik lokasi langsung pada peta.',
          ),
          findsOneWidget,
        );
        expect(find.text('Pilih Lokasi pada Peta'), findsOneWidget);
        expect(find.text('Isi Alamat Manual'), findsOneWidget);

        // Offline error state
        final offlineRepo = LocationRepository(
          photon: _FailingGeocodingService(),
          backend: _FailingGeocodingService(),
          nominatim: _FailingGeocodingService(),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider(
            key: const ValueKey('offline-provider'),
            create: (_) =>
                AddressSearchProvider(locationRepository: offlineRepo),
            child: const MaterialApp(
              key: ValueKey('offline-app'),
              home: AddressSearchScreen(),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'Jalan Mawar');
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.textContaining('Koneksi internet terputus'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
      },
    );

    testWidgets(
      'LocationPickerScreen mendukung fallback alamat manual dengan menjaga koordinat pin & status manual_user',
      (tester) async {
        final repo = LocationRepository(
          photon: PhotonGeocodingService(
            client: MockClient(
              (_) async => http.Response(jsonEncode({'features': []}), 200),
            ),
          ),
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        final initialRegionOnly = Address(
          formattedAddress: 'Keputih, Kec. Sukolilo, Surabaya, Jawa Timur',
          village: 'Keputih',
          district: 'Sukolilo',
          city: 'Surabaya',
          province: 'Jawa Timur',
          postalCode: '60111',
          latitude: -7.291234,
          longitude: 112.791234,
          locationSource: 'provider',
        );

        LocationPickerResult? picked;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      picked = await Navigator.push<LocationPickerResult>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LocationPickerScreen(
                            initialAddress: initialRegionOnly,
                            locationRepository: repo,
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Picker'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Picker'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Karena reverseResult tidak punya nama jalan, tampil pesan panduan isi manual
        expect(
          find.text('Isi nama jalan / gang secara manual →'),
          findsOneWidget,
        );

        // Cari alamat yang tidak ada di OSM -> muncul pesan fallback yang diminta
        await tester.enterText(
          find.byType(TextField).first,
          'Gang Rahayu IX Tidak Ada',
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Alamat belum ditemukan? Kamu bisa menentukan titik lokasi langsung pada peta.',
          ),
          findsOneWidget,
        );

        // Buka form alamat manual
        await tester.tap(find.text('Isi Manual'));
        await tester.pumpAndSettle();

        expect(find.text('Lengkapi Alamat Manual'), findsOneWidget);

        final fields = find.byType(TextField);
        // field[0] = top search bar, field[1..4] = manual sheet fields
        await tester.enterText(fields.at(1), 'Gang Rahayu IX');
        await tester.enterText(fields.at(2), '14A');
        await tester.enterText(fields.at(3), 'RT 02 RW 04');
        await tester.enterText(fields.at(4), 'Cat pagar hijau');

        await tester.tap(find.text('Simpan Alamat Manual'));
        await tester.pumpAndSettle();

        expect(find.text('Gang Rahayu IX No. 14A'), findsOneWidget);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(picked, isNotNull);
        expect(picked!.streetName, 'Gang Rahayu IX');
        expect(picked!.houseNumber, '14A');
        expect(picked!.isManualAddress, isTrue);
        expect(picked!.locationSource, 'manual_user');
        expect(picked!.city, 'Surabaya');
        expect(picked!.latitude, closeTo(-7.291234, 0.0001));
        expect(picked!.longitude, closeTo(112.791234, 0.0001));
      },
    );
  });

  group('Upgrade Pencarian Kategori, Singkatan, Typo & Validasi Koordinat', () {
    test(
      'mengenali singkatan kampus/instansi, niat kategori terdekat, toleransi typo, dan validasi koordinat',
      () {
        final variants = AddressQueryNormalizer.buildSearchVariants(
          'UNTAG Surabaya',
        );
        expect(
          variants.any(
            (v) => v.toLowerCase().contains('universitas 17 agustus 1945'),
          ),
          isTrue,
        );

        final govNormalized = AddressQueryNormalizer.normalize(
          'Kantor Camat Kalianget',
        );
        expect(govNormalized.toLowerCase(), contains('kantor kecamatan'));

        expect(
          AddressQueryNormalizer.prefersNearby('universitas terdekat'),
          isTrue,
        );
        final intent = AddressQueryNormalizer.detectCategoryIntent(
          'universitas terdekat',
        );
        expect(intent, isNotNull);
        expect(intent!.osmTags, contains('amenity:university'));

        // Toleransi typo tanpa nama kota: "Universtas 17 Agustus" / "Semolowrau"
        final candidates = [
          Address(
            formattedAddress:
                'Universitas 17 Agustus 1945 Surabaya, Jl. Semolowaru No. 45, Sukolilo, Surabaya',
            poiName: 'Universitas 17 Agustus 1945 Surabaya',
            streetName: 'Jalan Semolowaru',
            houseNumber: '45',
            district: 'Sukolilo',
            city: 'Surabaya',
            province: 'Jawa Timur',
            latitude: -7.298285,
            longitude: 112.767175,
            locationSource: 'provider',
            category: 'KAMPUS / PENDIDIKAN',
          ),
          Address(
            formattedAddress: 'Jalan Pahlawan, Bubutan, Surabaya',
            streetName: 'Jalan Pahlawan',
            city: 'Surabaya',
            province: 'Jawa Timur',
            latitude: -7.246,
            longitude: 112.737,
            locationSource: 'provider',
          ),
        ];

        final rankedTypo = AddressQueryNormalizer.filterAndRankWithAlternatives(
          candidates,
          'Universtas 17 Agustus',
        );
        expect(rankedTypo.results, isNotEmpty);
        expect(
          rankedTypo.results.first.poiName,
          'Universitas 17 Agustus 1945 Surabaya',
        );

        // Guard koordinat invalid (0,0 / NaN)
        expect(AddressQueryNormalizer.hasValidCoordinates(0.0, 0.0), isFalse);
        expect(
          AddressQueryNormalizer.hasValidCoordinates(double.nan, 112.7),
          isFalse,
        );
        expect(
          AddressQueryNormalizer.hasValidCoordinates(-7.298285, 112.767175),
          isTrue,
        );
      },
    );

    test(
      'pencarian kategori terdekat meneruskan osm_tag dan location_bias_scale=0.6 ke Photon',
      () async {
        Uri? capturedUri;
        final repo = LocationRepository(
          photon: PhotonGeocodingService(
            client: MockClient((req) async {
              capturedUri = req.url;
              return http.Response(
                jsonEncode({
                  'features': [
                    {
                      'geometry': {
                        'coordinates': [112.794445, -7.282356],
                      },
                      'properties': {
                        'osm_id': 8801,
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
              );
            }),
          ),
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        final results = await repo.searchAddress(
          'universitas terdekat',
          latitude: -7.285,
          longitude: 112.78,
        );

        expect(results, isNotEmpty);
        expect(results.first.category, 'KAMPUS / PENDIDIKAN');
        expect(capturedUri?.queryParameters['location_bias_scale'], '0.6');
        expect(capturedUri?.queryParameters['osm_tag'], 'amenity:university');
      },
    );

    testWidgets(
      'AddressSearchScreen menampilkan badge kategori, alternatif terdekat saat miss, dan menjaga koordinat invalid',
      (tester) async {
        final categoryRepo = LocationRepository(
          photon: PhotonGeocodingService(
            client: MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'features': [
                    {
                      'geometry': {
                        'coordinates': [113.9371, -7.0522],
                      },
                      'properties': {
                        'osm_id': 8901,
                        'osm_type': 'N',
                        'osm_key': 'amenity',
                        'osm_value': 'hospital',
                        'name': 'RSUD dr. H. Moh. Anwar',
                        'street': 'Jalan Dr. Cipto',
                        'city': 'Sumenep',
                        'state': 'Jawa Timur',
                        'country': 'Indonesia',
                      },
                    },
                  ],
                }),
                200,
              ),
            ),
          ),
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) =>
                AddressSearchProvider(locationRepository: categoryRepo),
            child: const MaterialApp(home: AddressSearchScreen()),
          ),
        );

        await tester.enterText(find.byType(TextField), 'RSUD Moh Anwar');
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('KESEHATAN'), findsOneWidget);
        expect(find.textContaining('RSUD dr. H. Moh. Anwar'), findsOneWidget);

        // Uji alternatif paling mendekati saat hasil persis kosong
        final approxRepo = LocationRepository(
          photon: PhotonGeocodingService(
            client: MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'features': [
                    {
                      'geometry': {
                        'coordinates': [112.752, -7.257],
                      },
                      'properties': {
                        'osm_id': 8902,
                        'osm_type': 'W',
                        'type': 'street',
                        'name': 'Poskesdes Harapan',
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
          ),
          backend: _EmptyBackendService(),
          nominatim: NominatimGeocodingService(
            client: MockClient((_) async => http.Response('[]', 200)),
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider(
            key: const ValueKey('approx-provider'),
            create: (_) => AddressSearchProvider(locationRepository: approxRepo),
            child: const MaterialApp(
              key: ValueKey('approx-app'),
              home: AddressSearchScreen(),
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'Klinikk Harapn Sentosa Makmur',
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Lokasi paling mendekati:'), findsOneWidget);
        expect(find.textContaining('Poskesdes Harapan'), findsOneWidget);
      },
    );
  });
}
