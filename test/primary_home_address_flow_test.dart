import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:city_courierapp/data/models/address_model.dart';
import 'package:city_courierapp/screens/home/shipping/add_sender_screen.dart';
import 'package:city_courierapp/screens/home/shipping/pickup_screen.dart';
import 'package:city_courierapp/screens/home/shipping/select_sender_screen.dart';
import 'package:city_courierapp/screens/profile/edit_profile_screen.dart';
import 'package:city_courierapp/screens/profile/favorite_address_screen.dart';
import 'package:city_courierapp/services/maps/geocoding_service.dart';
import 'package:city_courierapp/services/maps/location_repository.dart';

class _FakeGeocodingService implements GeocodingService {
  final Address? reverseResult;

  _FakeGeocodingService({this.reverseResult});

  @override
  Future<List<Address>> searchAddress(
    String query, {
    double? latitude,
    double? longitude,
    int limit = 5,
  }) async =>
      const [];

  @override
  Future<Address?> reverseGeocode(double lat, double lng) async =>
      reverseResult?.copyWith(latitude: lat, longitude: lng);

  @override
  Future<Address?> getPlaceDetails(String placeId) async => null;
}

void main() {
  group('Alur Alamat Utama Otomatis (Rumah) & Alamat Favorit', () {
    testWidgets(
      '1. EditProfileScreen menampilkan info otomatis Rumah, mengirim metadata alamat lengkap, dan menangani error API',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final fakeGeo = _FakeGeocodingService(
          reverseResult: Address(
            formattedAddress:
                'Jl. Raya Darmo No. 12, Dr. Soetomo, Kec. Tegalsari, Surabaya, Jawa Timur, 60264',
            streetName: 'Jl. Raya Darmo',
            houseNumber: '12',
            village: 'Dr. Soetomo',
            district: 'Tegalsari',
            city: 'Surabaya',
            province: 'Jawa Timur',
            postalCode: '60264',
            latitude: -7.2819,
            longitude: 112.7385,
            locationSource: 'provider',
          ),
        );
        final repo = LocationRepository(
          backend: fakeGeo,
          nominatim: fakeGeo,
          photon: fakeGeo,
        );

        Map<String, dynamic>? capturedMetadata;
        bool shouldFail = true;
        bool? popResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    popResult = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(
                          userData: const {
                            'id': 1,
                            'name': 'Andi Pratama',
                            'email': 'andi@gmail.com',
                            'phone': '081234567890',
                            'phone_verified': true,
                            'address': '',
                          },
                          locationRepository: repo,
                          onSaveProfileWithAddress: ({
                            required String name,
                            String? email,
                            String? address,
                            String? photoPath,
                            Map<String, dynamic>? addressMetadata,
                          }) async {
                            capturedMetadata = addressMetadata;
                            if (shouldFail) {
                              return {
                                'success': false,
                                'message': 'Gagal menyimpan alamat ke server.',
                              };
                            }
                            return {
                              'success': true,
                              'message':
                                  'Profil berhasil diperbarui dan alamat utama Rumah telah disimpan ke Alamat Favorit.',
                            };
                          },
                        ),
                      ),
                    );
                  },
                  child: const Text('Buka Edit Profil'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Buka Edit Profil'));
        await tester.pumpAndSettle();

        // Info kecil sesuai desain City Courier
        expect(
          find.text(
            'Alamat tempat tinggal yang kamu simpan akan otomatis menjadi alamat utama Rumah dan masuk ke Alamat Favorit.',
          ),
          findsOneWidget,
        );

        // Pilih lokasi dari peta
        await tester.tap(find.text('Pilih dari Peta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Isi catatan patokan opsional
        final notesField = find.widgetWithText(
          TextFormField,
          'Contoh: Pagar hitam sebelah apotek, titip ke satpam',
        );
        await tester.ensureVisible(notesField);
        await tester.enterText(notesField, 'Pagar hitam sebelah apotek');
        await tester.pump();

        // Skenario 11: API gagal menyimpan -> tampilkan pesan error & tetap di halaman
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(find.text('Gagal menyimpan alamat ke server.'), findsOneWidget);
        expect(find.byType(EditProfileScreen), findsOneWidget);

        // Verifikasi metadata alamat lengkap & koordinat diteruskan ke backend
        expect(capturedMetadata, isNotNull);
        expect(capturedMetadata!['street_name'], 'Jl. Raya Darmo');
        expect(capturedMetadata!['house_number'], '12');
        expect(capturedMetadata!['village_name'], 'Dr. Soetomo');
        expect(capturedMetadata!['subdistrict_name'], 'Tegalsari');
        expect(capturedMetadata!['city_name'], 'Surabaya');
        expect(capturedMetadata!['province_name'], 'Jawa Timur');
        expect(capturedMetadata!['postal_code'], '60264');
        expect(capturedMetadata!['notes'], 'Pagar hitam sebelah apotek');
        expect(capturedMetadata!['latitude'], isNotNull);
        expect(capturedMetadata!['longitude'], isNotNull);

        // Sekarang API berhasil -> kembali dengan popResult == true
        shouldFail = false;
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(popResult, isTrue);
      },
    );

    testWidgets(
      '2. FavoriteAddressScreen menampilkan badge Rumah & Alamat Utama serta mencegah duplikasi',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final homeAddress = {
          'id': 10,
          'label': 'Rumah',
          'name': 'Andi Pratama',
          'phone': '081234567890',
          'address': 'Jl. Raya Darmo No. 12, Surabaya',
          'subdistrict_name': 'Tegalsari',
          'city_name': 'Surabaya',
          'notes': 'Pagar hitam',
          'latitude': -7.2819,
          'longitude': 112.7385,
          'is_favorite': true,
          'is_default': true,
          'is_profile_home': true,
        };

        final officeAddress = {
          'id': 11,
          'label': 'Kantor',
          'name': 'Kantor Andi',
          'phone': '081234567890',
          'address': 'Jl. Basuki Rahmat No. 50, Surabaya',
          'city_name': 'Surabaya',
          'is_favorite': true,
          'is_default': false,
          'is_profile_home': false,
        };

        final kosAddress = {
          'id': 12,
          'label': 'Kos',
          'name': 'Kos Andi',
          'phone': '081234567890',
          'address': 'Jl. Nginden Baru III No. 27, Sukolilo, Surabaya',
          'city_name': 'Surabaya',
          'is_favorite': false,
          'is_default': false,
          'is_profile_home': false,
        };

        await tester.pumpWidget(
          MaterialApp(
            home: FavoriteAddressScreen(
              addressesFetcher: () async => [
                homeAddress,
                homeAddress, // duplikat defensif harus diabaikan
                officeAddress,
                kosAddress,
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alamat Favorit'), findsOneWidget);
        expect(
          find.text('Kelola alamat yang sering kamu gunakan'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('favorite_address_add_button')), findsOneWidget);
        expect(find.byKey(const Key('favorite_address_card_10')), findsOneWidget);
        expect(find.byKey(const Key('favorite_address_card_11')), findsOneWidget);
        expect(find.byKey(const Key('favorite_address_card_12')), findsOneWidget);
        expect(find.text('Rumah'), findsOneWidget);
        expect(find.text('Alamat Utama'), findsOneWidget);
        expect(find.textContaining('Tegalsari'), findsOneWidget);
        expect(find.text('Patokan: Pagar hitam'), findsOneWidget);
        expect(find.text('Kantor'), findsOneWidget);
        expect(find.text('Kos'), findsOneWidget);

        // Filter Favorit hanya menampilkan alamat dengan is_favorite == true (Rumah & Kantor)
        await tester.tap(find.byKey(const Key('favorite_address_filter_fav')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('favorite_address_card_10')), findsOneWidget);
        expect(find.byKey(const Key('favorite_address_card_11')), findsOneWidget);
        expect(find.byKey(const Key('favorite_address_card_12')), findsNothing);

        // Buka popup menu alamat non-utama & verifikasi latar belakang putih bersih (bukan pink M3)
        final menuBtn = tester.widget<PopupMenuButton<String>>(
          find.byKey(const Key('favorite_address_menu_11')),
        );
        expect(menuBtn.color, Colors.white);
        expect(menuBtn.surfaceTintColor, Colors.transparent);

        await tester.tap(find.byKey(const Key('favorite_address_menu_11')));
        await tester.pumpAndSettle();
        expect(find.text('Jadikan Alamat Utama'), findsOneWidget);
        expect(find.text('Hapus Alamat'), findsOneWidget);
      },
    );

    testWidgets(
      '3. PickupScreen & SelectSenderScreen tidak menampilkan badge pengirim, tombol biru alamat utama, maupun field kontak penjemputan',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final homeAddress = {
          'id': 10,
          'label': 'Rumah',
          'name': 'Andi Pratama',
          'phone': '081234567890',
          'address': 'Jl. Raya Darmo No. 12, Surabaya',
          'subdistrict_name': 'Tegalsari',
          'city_name': 'Surabaya',
          'latitude': -7.2819,
          'longitude': 112.7385,
          'is_favorite': true,
          'is_default': true,
          'is_profile_home': true,
        };

        await tester.pumpWidget(
          MaterialApp(
            home: PickupScreen(
              profileFetcher: () async => {
                'user': {
                  'id': 1,
                  'name': 'Andi Pratama',
                  'phone': '081234567890',
                  'primary_address': homeAddress,
                },
              },
              addressesFetcher: () async => [homeAddress],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tidak tampil di PickupScreen
        expect(find.byKey(const Key('pickup_account_owner_badge')), findsNothing);
        expect(
          find.byKey(const Key('pickup_use_primary_home_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('pickup_contact_name_field')), findsNothing);
        expect(find.text('Nama Kontak Penjemputan (Opsional)'), findsNothing);

        // Buka Pilih Alamat Penjemputan -> elemen tersebut juga tidak tampil di SelectSenderScreen
        await tester.tap(find.byKey(const Key('pickup_sender_selector')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pickup_account_owner_badge')), findsNothing);
        expect(
          find.byKey(const Key('pickup_use_primary_home_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('pickup_contact_name_field')), findsNothing);
        expect(find.text('Nama Kontak Penjemputan (Opsional)'), findsNothing);
        expect(find.textContaining('Nama Pengirim:'), findsNothing);
        expect(find.textContaining('Pakai Alamat Utama'), findsNothing);

        // Alamat Rumah tampil bersih di daftar SelectSenderScreen dengan badge Alamat Utama
        expect(find.text('Rumah'), findsOneWidget);
        expect(find.text('Alamat Utama'), findsOneWidget);

        await tester.tap(find.byKey(const Key('select_sender_card_10')));
        await tester.pumpAndSettle();

        expect(find.text('Andi Pratama (0812...)'), findsOneWidget);
      },
    );

    testWidgets(
      '4. AddSenderScreen menampilkan tampilan baru Tambah Pengirim Baru sesuai desain referensi',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const MaterialApp(
            home: AddSenderScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tambah Pengirim Baru'), findsOneWidget);
        expect(
          find.text('Lengkapi data pengirim & alamat pengiriman'),
          findsOneWidget,
        );
        expect(find.text('Nama Lengkap'), findsOneWidget);
        expect(find.text('Nomor Telepon'), findsOneWidget);
        expect(find.text('Alamat Lengkap'), findsOneWidget);
        expect(find.text('Pilih dari Peta'), findsOneWidget);
        expect(find.text('Wilayah'), findsOneWidget);
        expect(find.text('Pilih Kelurahan atau Kecamatan'), findsOneWidget);
        expect(find.text('Kode Pos (Opsional)'), findsOneWidget);
        expect(find.text('Gunakan & Simpan Lokasi'), findsOneWidget);
      },
    );

    testWidgets(
      '5. SelectSenderScreen menampilkan tampilan minimalis seragam dengan Alamat Favorit',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            home: SelectSenderScreen(
              title: 'Pilih Penerima',
              subtitle: 'Pilih penerima untuk pengiriman',
              addressesFetcher: () async => [
                {
                  'id': 1,
                  'label': 'Rumah',
                  'name': 'Princenton Andrew B Masrikat',
                  'phone': '085218574781',
                  'address': 'Real Estate Wisma Waru Indah, Wedoro, Waru',
                  'city_name': 'Sidoarjo',
                  'province_name': 'Jawa Timur',
                  'is_default': true,
                  'is_favorite': true,
                  'is_profile_home': true,
                },
                {
                  'id': 2,
                  'name': 'Fajar',
                  'phone': '085889017323',
                  'address': 'Gerbang Masuk Utama, Jl. Semolowaru No.45',
                  'city_name': 'Surabaya',
                  'is_default': false,
                  'is_favorite': true,
                },
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pilih Penerima'), findsOneWidget);
        expect(find.text('Pilih penerima untuk pengiriman'), findsOneWidget);
        expect(
          find.byKey(const Key('select_sender_filter_all')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('select_sender_filter_fav')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('select_sender_add_button')),
          findsOneWidget,
        );
        expect(find.text('Rumah'), findsOneWidget);
        expect(find.text('Alamat Utama'), findsOneWidget);
        expect(find.text('Fajar'), findsOneWidget);
        // Tidak lagi menampilkan tombol sticky besar lama di bawah layar
        expect(find.text('Tambah Penerima Baru'), findsNothing);
      },
    );
  });
}
