import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';

import '../services/tuya_qr_pairing.dart';

class PairCameraPage extends StatefulWidget {
  const PairCameraPage({super.key, required this.homeId});

  final int homeId;

  @override
  State<PairCameraPage> createState() => _PairCameraPageState();
}

class _PairCameraPageState extends State<PairCameraPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pair Camera'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.qr_code_2), text: 'QR Code'),
            Tab(icon: Icon(Icons.bluetooth), text: 'BLE Scan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _QrPairingTab(homeId: widget.homeId),
          _BlePairingTab(homeId: widget.homeId),
        ],
      ),
    );
  }
}

// ─────────────────────────── QR PAIRING TAB ───────────────────────────

class _QrPairingTab extends StatefulWidget {
  const _QrPairingTab({required this.homeId});
  final int homeId;

  @override
  State<_QrPairingTab> createState() => _QrPairingTabState();
}

class _QrPairingTabState extends State<_QrPairingTab> with AutomaticKeepAliveClientMixin {
  final _ssidCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String? _qrPayload;
  bool _starting = false;
  bool _pairing = false;
  bool _success = false;
  String? _status;
  String? _error;
  StreamSubscription<TuyaQrEvent>? _sub;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _autofillSsid();
  }

  Future<void> _autofillSsid() async {
    try {
      final ssid = await TuyaFlutterHaSdk.getSSID();
      if (mounted && ssid != null && ssid.isNotEmpty) {
        _ssidCtrl.text = ssid;
      }
    } catch (_) {}
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    if (_ssidCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'SSID dan password wajib diisi');
      return;
    }

    setState(() {
      _starting = true;
      _error = null;
      _status = 'Meminta token...';
    });

    try {
      final token = await TuyaFlutterHaSdk.getToken(homeId: widget.homeId);
      if (token == null || token.isEmpty) {
        throw PlatformException(code: 'NO_TOKEN', message: 'Token kosong');
      }

      _sub?.cancel();
      _sub = TuyaQrPairing.instance.events.listen((e) {
        if (!mounted) return;
        if (e.isQr) {
          setState(() {
            _qrPayload = e.qr;
            _pairing = true;
            _status = 'Arahkan QR ke lensa kamera (~15 cm). Tunggu beep.';
          });
        } else if (e.isSuccess) {
          setState(() {
            _pairing = false;
            _success = true;
            _status = 'Camera paired: ${e.deviceName ?? e.devId}';
          });
        } else if (e.isError) {
          setState(() {
            _pairing = false;
            _error = '${e.code}: ${e.message ?? "pairing failed"}';
          });
        }
      });

      await TuyaQrPairing.instance.start(
        token: token,
        ssid: _ssidCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      if (!mounted) return;
      setState(() {
        _pairing = true;
        _status = 'Generating QR code...';
      });
    } on PlatformException catch (e) {
      setState(() => _error = '${e.code}: ${e.message ?? "start failed"}');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _stop() async {
    try {
      await TuyaQrPairing.instance.stop();
    } catch (_) {}
    _sub?.cancel();
    if (mounted) {
      setState(() {
        _pairing = false;
        _qrPayload = null;
        _status = null;
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    if (_pairing) {
      TuyaQrPairing.instance.stop().catchError((_) {});
    }
    _ssidCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_success) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 80, color: Colors.green),
              const SizedBox(height: 16),
              Text(_status ?? 'Camera paired!', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Back to List'),
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            if (!_pairing) ...[
              const Text('1. Reset kamera sampai voice "scan QR code".'),
              const SizedBox(height: 4),
              const Text('2. Isi WiFi 2.4GHz (Tuya tidak support 5GHz).'),
              const SizedBox(height: 16),
              TextField(
                controller: _ssidCtrl,
                decoration: const InputDecoration(
                  labelText: 'WiFi SSID',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'WiFi Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              FilledButton(
                onPressed: _starting ? null : _start,
                child: _starting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Generate QR & Start Pairing'),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  children: [
                    if (_qrPayload != null)
                      QrImageView(
                        data: _qrPayload!,
                        version: QrVersions.auto,
                        size: 280,
                        backgroundColor: Colors.white,
                      )
                    else
                      const SizedBox(
                        height: 280,
                        width: 280,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    const SizedBox(height: 12),
                    Text(_status ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              OutlinedButton(
                onPressed: _stop,
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── BLE PAIRING TAB ───────────────────────────

class _BlePairingTab extends StatefulWidget {
  const _BlePairingTab({required this.homeId});
  final int homeId;

  @override
  State<_BlePairingTab> createState() => _BlePairingTabState();
}

class _BlePairingTabState extends State<_BlePairingTab> with AutomaticKeepAliveClientMixin {
  final _ssidCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  _BleStep _step = _BleStep.idle;
  Map<String, dynamic>? _device;
  String? _status;
  String? _error;
  StreamSubscription<Map<String, dynamic>>? _eventsSub;
  Timer? _timeoutTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _autofillSsid();
  }

  Future<void> _autofillSsid() async {
    try {
      final ssid = await TuyaFlutterHaSdk.getSSID();
      if (mounted && ssid != null && ssid.isNotEmpty) {
        _ssidCtrl.text = ssid;
      }
    } catch (_) {}
  }

  Future<void> _scan() async {
    setState(() {
      _step = _BleStep.scanning;
      _error = null;
      _status = 'Scanning BLE...';
      _device = null;
    });
    try {
      final dev = await TuyaFlutterHaSdk.discoverDeviceInfo();
      if (!mounted) return;
      if (dev == null || dev.isEmpty) {
        setState(() {
          _step = _BleStep.idle;
          _error = 'Tidak ada kamera. Pastikan kamera dalam pairing mode + Bluetooth + Location aktif.';
        });
        return;
      }
      setState(() {
        _device = Map<String, dynamic>.from(dev);
        _step = _BleStep.found;
      });
    } on PlatformException catch (e) {
      setState(() {
        _step = _BleStep.idle;
        _error = '${e.code}: ${e.message}';
      });
    }
  }

  Future<void> _pair() async {
    FocusScope.of(context).unfocus();
    if (_ssidCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'SSID dan password wajib diisi');
      return;
    }
    if (_device == null) return;

    setState(() {
      _step = _BleStep.pairing;
      _error = null;
      _status = 'Meminta token...';
    });

    _eventsSub?.cancel();
    _eventsSub = TuyaFlutterHaSdk.pairingEvents.listen((event) {
      if (!mounted) return;
      final type = (event['type'] ?? event['event'] ?? '').toString();
      if (type.contains('Success') || type == 'success') {
        _timeoutTimer?.cancel();
        setState(() {
          _step = _BleStep.done;
          _status = 'Camera paired!';
        });
      } else if (type.contains('Error') || type == 'error') {
        _timeoutTimer?.cancel();
        setState(() {
          _step = _BleStep.found;
          _error = 'Pairing error: ${event['message'] ?? type}';
        });
      } else {
        setState(() => _status = '${event['message'] ?? event['step'] ?? type}');
      }
    });

    try {
      final token = await TuyaFlutterHaSdk.getToken(homeId: widget.homeId);
      final dev = _device!;
      await TuyaFlutterHaSdk.startComboPairing(
        uuid: dev['uuid']?.toString() ?? '',
        productId: dev['productId']?.toString() ?? dev['pid']?.toString() ?? '',
        homeId: widget.homeId,
        ssid: _ssidCtrl.text.trim(),
        password: _passwordCtrl.text,
        token: token,
        deviceType: dev['deviceType'] is int
            ? dev['deviceType'] as int
            : int.tryParse(dev['deviceType']?.toString() ?? '0'),
        address: dev['address']?.toString(),
        flag: dev['flag'] is int
            ? dev['flag'] as int
            : int.tryParse(dev['flag']?.toString() ?? '0'),
        timeout: 120,
      );

      _timeoutTimer = Timer(const Duration(seconds: 150), () {
        if (mounted && _step == _BleStep.pairing) {
          setState(() {
            _step = _BleStep.found;
            _error = 'Timeout. Coba lagi.';
          });
        }
      });
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() {
          _step = _BleStep.found;
          _error = '${e.code}: ${e.message}';
        });
      }
    }
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _eventsSub?.cancel();
    _ssidCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: switch (_step) {
          _BleStep.idle => _buildIdle(),
          _BleStep.scanning => _buildBusy(),
          _BleStep.found => SingleChildScrollView(child: _buildFound()),
          _BleStep.pairing => _buildBusy(),
          _BleStep.done => _buildDone(),
        },
      ),
    );
  }

  Widget _buildIdle() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('1. Reset kamera (LED kedip cepat).'),
          const SizedBox(height: 4),
          const Text('2. Aktifkan Bluetooth + Location di HP.'),
          const SizedBox(height: 4),
          const Text('3. Dekatkan HP ke kamera.'),
          const SizedBox(height: 24),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          FilledButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.bluetooth_searching),
            label: const Text('Scan for Camera'),
          ),
        ],
      );

  Widget _buildBusy() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(_status ?? '...', textAlign: TextAlign.center),
        ],
      );

  Widget _buildFound() {
    final dev = _device ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: const [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Camera detected', style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 8),
                Text('Product ID: ${dev['productId'] ?? dev['pid'] ?? '-'}'),
                Text('Address: ${dev['address'] ?? '-'}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _ssidCtrl,
          decoration: const InputDecoration(labelText: 'WiFi SSID', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'WiFi Password', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 20),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        FilledButton(onPressed: _pair, child: const Text('Start Pairing')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _scan, child: const Text('Re-scan')),
      ],
    );
  }

  Widget _buildDone() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            const Text('Camera paired!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Back to List'),
            ),
          ],
        ),
      );
}

enum _BleStep { idle, scanning, found, pairing, done }
