import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';

import 'screens/login_page.dart';
import 'tuya_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await TuyaFlutterHaSdk.tuyaSdkInit(
      androidKey: TuyaConfig.androidAppKey,
      androidSecret: TuyaConfig.androidAppSecret,
      iosKey: TuyaConfig.iosAppKey,
      iosSecret: TuyaConfig.iosAppSecret,
    );
    debugPrint('Tuya SDK init OK');
  } catch (e, stack) {
    debugPrint('Tuya SDK init failed: $e');
    debugPrint('$stack');
  }

  // Plugin tuya_flutter_ha_sdk share 1 eventSink (pairingEvents) untuk
  // pairing + DP updates + status changes + dev info. Subscribe global biar
  // sink tidak null → onDpUpdate/onStatusChanged tidak NPE.
  const EventChannel('tuya_flutter_ha_sdk/pairingEvents')
      .receiveBroadcastStream()
      .listen((_) {}, onError: (_) {});

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tuya Camera POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}
