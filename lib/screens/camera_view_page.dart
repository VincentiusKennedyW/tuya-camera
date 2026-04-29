import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';

class CameraViewPage extends StatefulWidget {
  const CameraViewPage({super.key, required this.deviceId, required this.name});

  final String deviceId;
  final String name;

  @override
  State<CameraViewPage> createState() => _CameraViewPageState();
}

class _CameraViewPageState extends State<CameraViewPage> {
  bool _initialized = false;
  bool _streaming = false;
  String _status = 'Initializing...';
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _status = 'Loading capabilities...';
      _initialized = true;
    });
    String currentStep = 'capabilities';
    try {
      // initDevice di plugin punya bug: tidak pernah panggil result.success(),
      // jadi Future hang forever. Skip — listener registration is fire-and-forget.
      // ignore: unawaited_futures
      TuyaFlutterHaSdk.initDevice(devId: widget.deviceId);

      try {
        final caps = await TuyaFlutterHaSdk.getCameraCapabilities(
          deviceId: widget.deviceId,
        ).timeout(const Duration(seconds: 10));
        debugPrint('[CameraView] capabilities: $caps');
      } catch (e) {
        debugPrint('[CameraView] capabilities skip: $e');
      }

      if (!mounted) return;
      setState(() => _status = 'Waiting platform view...');
      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;
      setState(() => _status = 'Connecting P2P stream...');

      currentStep = 'startLiveStream';
      await TuyaFlutterHaSdk.startLiveStream(deviceId: widget.deviceId)
          .timeout(const Duration(seconds: 45));
      debugPrint('[CameraView] startLiveStream OK');

      if (!mounted) return;
      setState(() {
        _streaming = true;
        _status = '';
      });
    } on TimeoutException {
      final hint = switch (currentStep) {
        'capabilities' => 'getCameraCapabilities timeout. Kamera mungkin belum fully sync — tunggu 30 detik & retry.',
        'startLiveStream' => 'P2P stream timeout. Kemungkinan: (a) network block UDP, (b) kamera offline, (c) region mismatch.',
        _ => 'Timeout di step: $currentStep',
      };
      if (mounted) setState(() => _error = hint);
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _error = '[$currentStep] ${e.code}: ${e.message}');
      }
    } catch (e) {
      if (mounted) setState(() => _error = '[$currentStep] $e');
    }
  }

  Future<void> _stop() async {
    try {
      await TuyaFlutterHaSdk.stopLiveStream(deviceId: widget.deviceId);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _streaming = false;
        _status = 'Stopped';
      });
    }
  }

  Future<void> _retry() async {
    await _stop();
    await _start();
  }

  @override
  void dispose() {
    if (_streaming) {
      TuyaFlutterHaSdk.stopLiveStream(deviceId: widget.deviceId).catchError((_) {});
    }
    super.dispose();
  }

  Widget _buildPlatformView() {
    final params = {'deviceId': widget.deviceId};
    if (Platform.isIOS) {
      return UiKitView(
        key: ValueKey('tuya_camera_view_${widget.deviceId}'),
        viewType: 'tuya_camera_view',
        creationParams: params,
        creationParamsCodec: const StandardMessageCodec(),
      );
    }
    return AndroidView(
      key: ValueKey('tuya_camera_view_${widget.deviceId}'),
      viewType: 'tuya_camera_view',
      creationParams: params,
      creationParamsCodec: const StandardMessageCodec(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = !_streaming && _error == null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.name),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_streaming ? Icons.stop : Icons.play_arrow),
            onPressed: () async {
              if (_streaming) {
                await _stop();
              } else {
                await _start();
              }
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _retry),
        ],
      ),
      body: Stack(
        children: [
          // Always render the platform view once initDevice succeeded —
          // native side handles surface attachment and frame rendering.
          if (_initialized) Positioned.fill(child: _buildPlatformView()),

          if (isBusy)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    _status,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_error!, style: const TextStyle(color: Colors.white)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _retry,
                        child: const Text('Retry', style: TextStyle(color: Colors.white)),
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
