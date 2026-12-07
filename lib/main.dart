import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:city_courierapp/screens/home_screen.dart';
import 'package:city_courierapp/services/courier/courier_status_service.dart';
import 'package:city_courierapp/services/deep_link_service.dart';
import 'package:city_courierapp/services/token_store.dart';
import 'package:city_courierapp/screens/courier/ci_word/wallet/dompet_screen.dart';
import 'package:city_courierapp/screens/profile/daftar_kurir/daftar_kurir_data.dart';

/// Global route observer - screens can subscribe to detect when they become
/// visible again (e.g. after Navigator.pop from a child screen).
final RouteObserver<ModalRoute> routeObserver = RouteObserver<ModalRoute>();

/// Global navigator key - dipakai router global (cold-start deep link).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  // Keamanan: di build rilis, print()/debugPrint() dibungkam agar token/PII tidak bocor ke logcat.
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  runZoned(
    _bootstrap,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) {
        if (!kReleaseMode) parent.print(zone, line);
      },
    ),
  );
}

Future<void> _bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e, st) {
    debugPrint('[Main] Firebase.initializeApp warning: $e\n$st');
  }

  // Siapkan deep link sebelum runApp agar cold-start tidak terlewat (PRD §32).
  await DeepLinkService.instance.init();
  final initialLink = await DeepLinkService.instance.getInitialLink();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CourierStatusService()),
        ChangeNotifierProvider(create: (_) => DaftarKurirData()),
      ],
      child: const MyApp(),
    ),
  );

  if (initialLink != null) {
    _openColdStartWalletLink(initialLink);
  }
}

/// Cold start dari deep link citycourier://dana/binding/{success,failed}
/// -> arahkan langsung ke dompet kurir agar status koneksi terlihat.
Future<void> _openColdStartWalletLink(Uri uri) async {
  final isOvo = DeepLinkService.instance.isOvoSuccess(uri) ||
      DeepLinkService.instance.isOvoFailed(uri);
  final isDana = DeepLinkService.instance.isDanaSuccess(uri) ||
      DeepLinkService.instance.isDanaFailed(uri);
  if (!isOvo && !isDana) {
    return;
  }

  // Butuh sesi login. Jika belum login, biarkan landing screen menangani.
  final token = await TokenStore.read();
  if (token == null) return;

  await WidgetsBinding.instance.endOfFrame;

  final navigator = navigatorKey.currentState;
  if (navigator == null) return;

  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const DompetScreen()),
    (route) => route.isFirst,
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFEC5B13),
      brightness: Brightness.light,
    );
    final lightScheme = baseScheme.copyWith(
      surface: Colors.white,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: const Color(0xFFF8FAFC),
      surfaceContainerHighest: const Color(0xFFF1F5F9),
      surfaceTint: Colors.transparent,
    );

    return MaterialApp(
      title: 'City Courier',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        canvasColor: Colors.white,
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        cardTheme: const CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          modalBackgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          shadowColor: const Color(0x26000000),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        menuTheme: const MenuThemeData(
          style: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(Colors.white),
            surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
          ),
        ),
      ),
      navigatorObservers: [routeObserver],
      navigatorKey: navigatorKey,
      home: const HomeScreen(),
    );
  }
}
