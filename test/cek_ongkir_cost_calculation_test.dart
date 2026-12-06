import 'dart:async';
import 'dart:convert';
import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/screens/home/cek_ongkir/cek_ongkir_screen.dart';
import 'package:city_courierapp/screens/home/cek_ongkir/estimation_result_screen.dart';
import 'package:city_courierapp/screens/maps/location_picker_screen.dart';
import 'package:city_courierapp/services/shipping/rajaongkir_matcher_service.dart';
import 'package:city_courierapp/services/shipping/rajaongkir_parser.dart';
import 'package:city_courierapp/services/shipping/rajaongkir_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  setUp(() {
    RajaOngkirService.tokenReaderOverride = () async => null;
  });

  tearDown(() {
    RajaOngkirService.httpGetOverride = null;
    RajaOngkirService.httpPostOverride = null;
    RajaOngkirService.tokenReaderOverride = null;
    RajaOngkirMatcherService.clearLiveRegionCache();
  });

  group('Cek Ongkir Cost Calculation & Recovery', () {
    test(
      'RajaOngkirParser maps POS, TIKI, SiCepat, JNE, J&T even when code is unknown',
      () {
        expect(
          RajaOngkirParser.resolveCourierName(
            name: 'UNKNOWN',
            code: 'unknown',
            service: 'GOKIL',
            description: 'Cargo Kilat',
          ),
          'SiCepat',
        );
        expect(
          RajaOngkirParser.resolveCourierName(
            name: '',
            code: 'unknown',
            service: 'POS KARGO',
            description: 'Pos Indonesia Kargo',
          ),
          'POS Indonesia',
        );
        expect(
          RajaOngkirParser.resolveCourierName(
            name: null,
            code: 'unknown',
            service: 'TRC',
            description: 'Trucking',
          ),
          'TIKI',
        );
        expect(
          RajaOngkirParser.resolveCourierName(
            name: null,
            code: 'unknown',
            service: 'ECO',
            description: 'Economy Service',
          ),
          'TIKI',
        );
        expect(
          RajaOngkirParser.resolveCourierName(
            name: null,
            code: 'unknown',
            service: 'JTR',
            description: 'JNE Trucking',
          ),
          'JNE',
        );
        expect(
          RajaOngkirParser.resolveCourierName(
            name: null,
            code: 'unknown',
            service: 'EZ',
            description: 'Reguler',
          ),
          'J&T Express',
        );
      },
    );

    test(
      'RajaOngkirService.calculateCost validates empty region IDs and invalid weights before HTTP',
      () async {
        int calls = 0;
        RajaOngkirService.httpPostOverride = (uri, headers, body) async {
          calls++;
          return http.Response('{}', 200);
        };

        final emptyOrigin = await RajaOngkirService.calculateCost(
          origin: '',
          destination: '5880',
          weight: 1000,
          courier: 'jne',
        );
        expect(emptyOrigin['success'], false);
        expect(emptyOrigin['error_code'], 'REGION_ID_INVALID');

        final zeroWeight = await RajaOngkirService.calculateCost(
          origin: '5895',
          destination: '5880',
          weight: 0,
          courier: 'jne',
        );
        expect(zeroWeight['success'], false);
        expect(zeroWeight['error_code'], 'VALIDATION_ERROR');

        final overWeight = await RajaOngkirService.calculateCost(
          origin: '5895',
          destination: '5880',
          weight: 1000001,
          courier: 'jne',
        );
        expect(overWeight['success'], false);
        expect(overWeight['error_code'], 'VALIDATION_ERROR');
        expect(calls, 0);
      },
    );

    test(
      'RajaOngkirMatcherService.match enriches old village ID response with live Komerce District IDs (5895 & 5880)',
      () async {
        RajaOngkirService.httpPostOverride = (uri, headers, body) async {
          final payload = json.decode(body) as Map<String, dynamic>;
          final dist = (payload['district'] ?? '').toString().toLowerCase();
          if (dist.contains('sukolilo')) {
            return http.Response(
              json.encode({
                'matched': true,
                'rajaongkir_region_id': '69315',
                'rajaongkir_city_id': '',
                'province_name': 'Jawa Timur',
                'city_name': 'Surabaya',
                'district_name': 'Sukolilo',
                'village': 'Gebang Putih',
                'postal_code': '60117',
                'source': 'komerce_api',
              }),
              200,
            );
          }
          return http.Response(
            json.encode({
              'matched': true,
              'rajaongkir_region_id': '69242',
              'rajaongkir_city_id': '',
              'province_name': 'Jawa Timur',
              'city_name': 'Surabaya',
              'district_name': 'Baratajaya',
              'village': 'Baratajaya',
              'postal_code': '60284',
              'source': 'komerce_api',
            }),
            200,
          );
        };

        RajaOngkirService.httpGetOverride = (uri, headers) async {
          final path = uri.path;
          if (path.endsWith('/shipping/provinces')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 18, 'name': 'JAWA TIMUR'},
                ],
              }),
              200,
            );
          }
          if (path.endsWith('/shipping/cities')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 577, 'name': 'SURABAYA'},
                ],
              }),
              200,
            );
          }
          if (path.endsWith('/shipping/districts')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 5895, 'name': 'SUKOLILO'},
                  {'id': 5880, 'name': 'GUBENG'},
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        };

        final sukolilo = await RajaOngkirMatcherService.match(
          latitude: -7.2892,
          longitude: 112.7897,
          fullAddress: 'Gebang Putih, Sukolilo, Surabaya, Jawa Timur',
          village: 'Gebang Putih',
          district: 'Sukolilo',
          city: 'Surabaya',
          province: 'Jawa Timur',
        );
        expect(sukolilo['matched'], true);
        expect(sukolilo['rajaongkir_district_id'], '5895');
        expect(sukolilo['rajaongkir_region_id'], '5895');
        expect(sukolilo['rajaongkir_city_id'], '577');
        expect(sukolilo['rajaongkir_village_id'], '69315');

        final baratajaya = await RajaOngkirMatcherService.match(
          latitude: -7.2951,
          longitude: 112.7618,
          fullAddress: 'Baratajaya, Gubeng, Surabaya, Jawa Timur',
          village: 'Baratajaya',
          district: 'Baratajaya',
          city: 'Surabaya',
          province: 'Jawa Timur',
        );
        expect(baratajaya['matched'], true);
        expect(baratajaya['rajaongkir_district_id'], '5880');
        expect(baratajaya['rajaongkir_region_id'], '5880');
        expect(baratajaya['rajaongkir_city_id'], '577');
      },
    );

    testWidgets(
      'EstimationResultScreen recovers Sukolilo -> Baratajaya 10 Kg via Komerce District IDs after 400 and shows real services',
      (tester) async {
        final recordedCostPayloads = <Map<String, dynamic>>[];

        RajaOngkirService.httpGetOverride = (uri, headers) async {
          if (uri.path.endsWith('/shipping/provinces')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 18, 'name': 'JAWA TIMUR'},
                ],
              }),
              200,
            );
          }
          if (uri.path.endsWith('/shipping/cities')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 577, 'name': 'SURABAYA'},
                ],
              }),
              200,
            );
          }
          if (uri.path.endsWith('/shipping/districts')) {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {'id': 5895, 'name': 'SUKOLILO'},
                  {'id': 5880, 'name': 'GUBENG'},
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        };

        RajaOngkirService.httpPostOverride = (uri, headers, body) async {
          final payload = json.decode(body) as Map<String, dynamic>;
          recordedCostPayloads.add(payload);
          if (payload['origin'] == '69315' && payload['destination'] == '69242') {
            return http.Response(
              json.encode({
                'success': false,
                'error_code': 'REGION_ID_INVALID',
                'message': 'ID kecamatan tidak valid pada provider pengiriman.',
              }),
              400,
            );
          }
          if (payload['origin'] == '5895' && payload['destination'] == '5880') {
            return http.Response(
              json.encode({
                'success': true,
                'data': [
                  {
                    'code': 'sicepat',
                    'name': 'SiCepat Ekspres',
                    'costs': [
                      {
                        'service': 'GOKIL',
                        'description': 'Cargo Kilat',
                        'cost': [
                          {'value': 31400, 'etd': '3-5 day'}
                        ],
                      },
                    ],
                  },
                  {
                    'code': 'tiki',
                    'name': 'Citra Van Titipan Kilat (TIKI)',
                    'costs': [
                      {
                        'service': 'TRC',
                        'description': 'Trucking',
                        'cost': [
                          {'value': 34000, 'etd': '6 day'}
                        ],
                      },
                    ],
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 400);
        };

        await tester.pumpWidget(
          const MaterialApp(
            home: EstimationResultScreen(
              origin: 'Sukolilo, Surabaya',
              originId: '69315',
              destination: 'Baratajaya, Surabaya',
              destinationId: '69242',
              weight: 10.0,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(recordedCostPayloads.length, 2);
        expect(recordedCostPayloads[0]['weight'], 10000);
        expect(recordedCostPayloads[1]['origin'], '5895');
        expect(recordedCostPayloads[1]['destination'], '5880');
        expect(recordedCostPayloads[1]['weight'], 10000);

        expect(find.text('Sukolilo, Surabaya'), findsOneWidget);
        expect(find.text('Baratajaya, Surabaya'), findsOneWidget);
        expect(find.text('10.0 Kg'), findsOneWidget);
        expect(find.text('SiCepat Ekspres - GOKIL'), findsOneWidget);
        expect(find.text('Rp 31.400'), findsOneWidget);
        expect(find.text('Citra Van Titipan Kilat (TIKI) - TRC'), findsOneWidget);
        expect(find.text('Rp 34.000'), findsOneWidget);
      },
    );

    testWidgets(
      'EstimationResultScreen handles 401 API_KEY_INVALID, empty state, timeout & guarded Coba Lagi retry',
      (tester) async {
        // 1. API_KEY_INVALID (401) must show API key message, NOT login required message
        RajaOngkirService.httpPostOverride = (uri, headers, body) async {
          return http.Response(
            json.encode({
              'success': false,
              'error_code': 'API_KEY_INVALID',
              'message': 'API Key ongkos kirim tidak valid atau ditolak provider.',
            }),
            401,
          );
        };

        await tester.pumpWidget(
          const MaterialApp(
            home: EstimationResultScreen(
              origin: 'Sukolilo, Surabaya',
              originId: '5895',
              destination: 'Gubeng, Surabaya',
              destinationId: '5880',
              weight: 0.5,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('API Key ongkos kirim tidak valid atau ditolak provider.'),
          findsOneWidget,
        );
        expect(find.text('Coba Lagi'), findsOneWidget);

        // 2. Empty service list renders Empty State + Coba Lagi
        RajaOngkirService.httpPostOverride = (uri, headers, body) async {
          return http.Response(
            json.encode({
              'success': false,
              'error_code': 'NO_SERVICES_AVAILABLE',
              'message': 'Tidak ada layanan pengiriman tersedia untuk rute ini.',
            }),
            200,
          );
        };

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();
        expect(
          find.text('Tidak ada layanan pengiriman tersedia\nuntuk rute ini.'),
          findsOneWidget,
        );
        expect(find.text('Coba Lagi'), findsOneWidget);

        // 3. Timeout on retry -> subsequent retry succeeds without duplicate concurrent calls
        int attempt = 0;
        final Completer<http.Response> slowCompleter = Completer<http.Response>();
        RajaOngkirService.httpPostOverride = (uri, headers, body) {
          attempt++;
          if (attempt == 1) {
            return Future.error(TimeoutException('timed out'));
          }
          return slowCompleter.future;
        };

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Waktu koneksi ke server habis'), findsOneWidget);

        // Tap Coba Lagi once (enters loading, spinner visible, in-flight request = 2)
        await tester.tap(find.text('Coba Lagi'));
        await tester.pump();
        expect(attempt, 2);

        slowCompleter.complete(
          http.Response(
            json.encode({
              'success': true,
              'data': [
                {
                  'code': 'jne',
                  'name': 'JNE',
                  'costs': [
                    {
                      'service': 'REG',
                      'description': 'Layanan Reguler',
                      'cost': [
                        {'value': 6000, 'etd': '1-2 day'}
                      ],
                    },
                  ],
                },
              ],
            }),
            200,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('JNE - REG'), findsOneWidget);
        expect(find.text('Rp 6.000'), findsOneWidget);
      },
    );

    testWidgets(
      'CekOngkirScreen rejects negative, zero, and > 1000 Kg weight before navigating',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: CekOngkirScreen(
              onPickLocation: (isSender, initial) async {
                return LocationPickerResult(
                  address: Address(
                    formattedAddress: isSender
                        ? 'Sukolilo, Surabaya'
                        : 'Baratajaya, Gubeng, Surabaya',
                    district: isSender ? 'Sukolilo' : 'Gubeng',
                    city: 'Surabaya',
                    province: 'Jawa Timur',
                    latitude: -7.29,
                    longitude: 112.78,
                    locationSource: 'manual_pin',
                  ),
                  latitude: -7.29,
                  longitude: 112.78,
                  isRajaOngkirMatched: true,
                  rajaOngkirMatch: {
                    'matched': true,
                    'district_name': isSender ? 'Sukolilo' : 'Gubeng',
                    'city_name': 'Surabaya',
                    'rajaongkir_district_id': isSender ? '5895' : '5880',
                    'rajaongkir_city_id': '577',
                  },
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Pilih lokasi asal di peta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih lokasi tujuan di peta'));
        await tester.pumpAndSettle();

        // Zero weight
        final cekButton = find.widgetWithText(ElevatedButton, 'Cek Ongkir');
        await tester.ensureVisible(cekButton);
        await tester.tap(cekButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text('Masukkan berat barang (Kg) atau dimensi terlebih dahulu.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(cekButton)).hideCurrentSnackBar();
        await tester.pump(const Duration(seconds: 1));

        // Negative weight
        final weightField = find.byType(TextField).first;
        await tester.enterText(weightField, '-5');
        await tester.tap(cekButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text('Berat barang tidak boleh bernilai negatif.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(cekButton)).hideCurrentSnackBar();
        await tester.pump(const Duration(seconds: 1));

        // Over limit (> 1000 Kg)
        await tester.enterText(weightField, '1200');
        await tester.tap(cekButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text('Berat barang maksimal 1.000 Kg per pengiriman.'),
          findsOneWidget,
        );
      },
    );
  });
}
