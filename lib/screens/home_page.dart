import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';
import 'login_page.dart';
import 'pair_camera_page.dart';
import 'camera_view_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _homes = [];
  int? _selectedHomeId;
  List<Map<String, dynamic>> _cameras = [];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await TuyaFlutterHaSdk.getHomeList();
      final homes = (raw as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _homes = homes;

      if (homes.isEmpty) {
        await _createDefaultHome();
        final raw2 = await TuyaFlutterHaSdk.getHomeList();
        _homes = (raw2 as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }

      if (_homes.isNotEmpty) {
        _selectedHomeId = _readHomeId(_homes.first);
        await _loadCameras();
      }
    } on PlatformException catch (e) {
      _error = '${e.code}: ${e.message ?? "load failed"}';
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int? _readHomeId(Map<String, dynamic> home) {
    final v = home['homeId'] ?? home['id'] ?? home['home_id'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  Future<void> _createDefaultHome() async {
    await TuyaFlutterHaSdk.createHome(
      name: 'My Home',
      geoName: 'Jakarta',
      rooms: const ['Living Room'],
      latitude: -6.2,
      longitude: 106.816666,
    );
  }

  Future<void> _loadCameras() async {
    if (_selectedHomeId == null) return;
    try {
      final list = await TuyaFlutterHaSdk.listCameras(homeId: _selectedHomeId!);
      _cameras = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } on PlatformException catch (e) {
      _error = 'listCameras: ${e.message}';
    }
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    try {
      await TuyaFlutterHaSdk.userLogout();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _openPairing() async {
    if (_selectedHomeId == null) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PairCameraPage(homeId: _selectedHomeId!),
      ),
    );
    if (result == true) await _loadCameras();
  }

  void _openCamera(Map<String, dynamic> cam) {
    final id = cam['devId'] as String?;
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CameraViewPage(deviceId: id, name: cam['name'] as String? ?? id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cameras'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _bootstrap,
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      floatingActionButton: _selectedHomeId == null
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Pair Camera'),
              onPressed: _openPairing,
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _bootstrap,
                  child: _cameras.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Icon(Icons.videocam_off, size: 64, color: Colors.grey),
                            SizedBox(height: 12),
                            Center(
                              child: Text(
                                'Belum ada kamera.\nTap "Pair Camera" untuk mulai.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          itemCount: _cameras.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final c = _cameras[i];
                            final online = c['isOnline'] == true || c['online'] == true;
                            return ListTile(
                              leading: Icon(
                                Icons.videocam,
                                color: online ? Colors.green : Colors.grey,
                              ),
                              title: Text(c['name']?.toString() ?? 'Unnamed'),
                              subtitle: Text(c['devId']?.toString() ?? ''),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openCamera(c),
                            );
                          },
                        ),
                ),
    );
  }
}
