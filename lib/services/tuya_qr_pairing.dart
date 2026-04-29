import 'package:flutter/services.dart';

class TuyaQrPairing {
  TuyaQrPairing._();
  static final TuyaQrPairing instance = TuyaQrPairing._();

  static const _method = MethodChannel('com.intynet.cam/tuya_qr');
  static const _events = EventChannel('com.intynet.cam/tuya_qr_events');

  Stream<TuyaQrEvent> get events => _events
      .receiveBroadcastStream()
      .map((e) => TuyaQrEvent.fromMap(Map<String, dynamic>.from(e as Map)));

  /// Mulai QR pairing. Native side akan fire events:
  ///   - `{ type: 'qr', qr: '...encoded...' }`      → tampilkan QR
  ///   - `{ type: 'success', devId, name }`         → kamera ter-pair
  ///   - `{ type: 'error', code, message }`         → gagal
  Future<void> start({
    required String token,
    required String ssid,
    required String password,
    int timeout = 120,
  }) {
    return _method.invokeMethod('startQrPairing', {
      'token': token,
      'ssid': ssid,
      'password': password,
      'timeout': timeout,
    });
  }

  Future<void> stop() => _method.invokeMethod('stopQrPairing');
}

class TuyaQrEvent {
  TuyaQrEvent({required this.type, this.qr, this.code, this.message, this.devId, this.deviceName});

  factory TuyaQrEvent.fromMap(Map<String, dynamic> m) => TuyaQrEvent(
        type: (m['type'] ?? '').toString(),
        qr: m['qr']?.toString(),
        code: m['code']?.toString(),
        message: m['message']?.toString(),
        devId: m['devId']?.toString(),
        deviceName: m['name']?.toString(),
      );

  final String type;
  final String? qr;
  final String? code;
  final String? message;
  final String? devId;
  final String? deviceName;

  bool get isQr => type == 'qr';
  bool get isSuccess => type == 'success';
  bool get isError => type == 'error';

  @override
  String toString() => 'TuyaQrEvent($type, qr=${qr?.length}, devId=$devId, msg=$message)';
}
