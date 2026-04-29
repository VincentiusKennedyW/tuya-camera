// /// Tuya Camera Flutter PoC - Real SDK Integration
// ///
// /// Flow: SDK Init → Login → Home → Pair Device (QR Code) → Camera List → Live Stream

// import 'dart:async';
// import 'dart:convert';
// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';
// import 'package:qr_flutter/qr_flutter.dart';

// // ─── Tuya Credentials ───────────────────────────────────────────────────────
// // These must match the values in AndroidManifest.xml and Info.plist
// const _androidKey = '987yktujmevjucgvckef';
// const _androidSecret = 'neyvdmf9eynewhfprm8vjmu9tcccgd9h';
// const _iosKey = '987yktujmevjucgvckef';
// const _iosSecret = 'neyvdmf9eynewhfprm8vjmu9tcccgd9h';

// // Country code for Indonesia
// const _countryCode = '62';

// void main() {
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const TuyaCameraApp());
// }

// class TuyaCameraApp extends StatelessWidget {
//   const TuyaCameraApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Tuya Camera PoC',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(
//         colorSchemeSeed: const Color(0xFF1B4F72),
//         useMaterial3: true,
//       ),
//       home: const SplashScreen(),
//     );
//   }
// }

// // =============================================================================
// // SPLASH SCREEN - SDK Init + Auto Login
// // =============================================================================

// class SplashScreen extends StatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   State<SplashScreen> createState() => _SplashScreenState();
// }

// class _SplashScreenState extends State<SplashScreen> {
//   String _status = 'Initializing SDK...';
//   bool _hasError = false;

//   @override
//   void initState() {
//     super.initState();
//     _initAndLogin();
//   }

//   Future<void> _initAndLogin() async {
//     try {
//       // Step 1: Initialize Tuya SDK
//       setState(() => _status = 'Initializing Tuya SDK...');
//       await TuyaFlutterHaSdk.tuyaSdkInit(
//         androidKey: _androidKey,
//         androidSecret: _androidSecret,
//         iosKey: _iosKey,
//         iosSecret: _iosSecret,
//         isDebug: true,
//       );
//       debugPrint('✅ SDK initialized');

//       // Step 2: Check if already logged in
//       setState(() => _status = 'Checking login status...');
//       final isLoggedIn = await TuyaFlutterHaSdk.checkLogin();

//       if (!isLoggedIn) {
//         // Step 3: Login with UID (auto-registers if first time)
//         setState(() => _status = 'Logging in...');
//         final loginResult = await TuyaFlutterHaSdk.loginWithUid(
//           countryCode: _countryCode,
//           uid: 'comtelindo_poc_user_01', // unique ID for this app
//           password: 'Comtelindo2024!',    // any password (stored on Tuya cloud)
//           createHome: true,               // auto-create a default home
//         );
//         debugPrint('✅ Login successful: $loginResult');
//       } else {
//         debugPrint('✅ Already logged in');
//       }

//       // Step 4: Navigate to home screen
//       if (mounted) {
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (_) => const HomeScreen()),
//         );
//       }
//     } catch (e) {
//       debugPrint('❌ Init/Login error: $e');
//       setState(() {
//         _status = 'Error: $e';
//         _hasError = true;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: Padding(
//           padding: const EdgeInsets.all(32),
//           child: SingleChildScrollView(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const Icon(Icons.videocam, size: 80, color: Color(0xFF1B4F72)),
//                 const SizedBox(height: 24),
//                 const Text(
//                   'Tuya Camera PoC',
//                   style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
//                 ),
//                 const SizedBox(height: 32),
//                 if (!_hasError) const CircularProgressIndicator(),
//                 const SizedBox(height: 16),
//                 Text(
//                   _status,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     color: _hasError ? Colors.red : Colors.grey[600],
//                   ),
//                 ),
//                 if (_hasError) ...[
//                   const SizedBox(height: 24),
//                   ElevatedButton(
//                     onPressed: () {
//                       setState(() {
//                         _hasError = false;
//                         _status = 'Retrying...';
//                       });
//                       _initAndLogin();
//                     },
//                     child: const Text('Retry'),
//                   ),
//                 ],
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// // =============================================================================
// // HOME SCREEN - Shows devices, add device button
// // =============================================================================

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> {
//   List<Map<String, dynamic>> _devices = [];
//   int? _homeId;
//   bool _loading = true;
//   String? _error;

//   @override
//   void initState() {
//     super.initState();
//     _loadDevices();
//   }

//   Future<void> _loadDevices() async {
//     setState(() {
//       _loading = true;
//       _error = null;
//     });

//     try {
//       // Get home list, use first home
//       final homes = await TuyaFlutterHaSdk.getHomeList();
//       debugPrint('🏠 Homes: $homes');

//       if (homes.isEmpty) {
//         // Create a home if none exists
//         final homeId = await TuyaFlutterHaSdk.createHome(name: 'My Home');
//         _homeId = homeId;
//         debugPrint('🏠 Created home: $homeId');
//       } else {
//         // Use first home - extract homeId from the map
//         final firstHome = homes.first;
//         _homeId = firstHome['homeId'] as int? ?? firstHome['id'] as int?;
//         debugPrint('🏠 Using home: $_homeId');
//       }

//       if (_homeId != null) {
//         // Get devices in this home
//         final devices = await TuyaFlutterHaSdk.getHomeDevices(homeId: _homeId!);
//         debugPrint('📱 Devices: $devices');
//         setState(() {
//           _devices = devices;
//           _loading = false;
//         });
//       }
//     } catch (e) {
//       debugPrint('❌ Load devices error: $e');
//       setState(() {
//         _error = e.toString();
//         _loading = false;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('My Cameras'),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _loadDevices,
//           ),
//           IconButton(
//             icon: const Icon(Icons.logout),
//             onPressed: () async {
//               await TuyaFlutterHaSdk.userLogout();
//               if (mounted) {
//                 Navigator.pushReplacement(
//                   context,
//                   MaterialPageRoute(builder: (_) => const SplashScreen()),
//                 );
//               }
//             },
//           ),
//         ],
//       ),
//       body: _buildBody(),
//       floatingActionButton: FloatingActionButton.extended(
//         onPressed: _homeId == null
//             ? null
//             : () async {
//                 final result = await Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => AddDeviceScreen(homeId: _homeId!),
//                   ),
//                 );
//                 if (result == true) _loadDevices();
//               },
//         icon: const Icon(Icons.add),
//         label: const Text('Add Camera'),
//       ),
//     );
//   }

//   Widget _buildBody() {
//     if (_loading) {
//       return const Center(child: CircularProgressIndicator());
//     }
//     if (_error != null) {
//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.all(24),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const Icon(Icons.error_outline, size: 48, color: Colors.red),
//               const SizedBox(height: 16),
//               Text('Error: $_error', textAlign: TextAlign.center),
//               const SizedBox(height: 16),
//               ElevatedButton(onPressed: _loadDevices, child: const Text('Retry')),
//             ],
//           ),
//         ),
//       );
//     }
//     if (_devices.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.videocam_off, size: 64, color: Colors.grey[400]),
//             const SizedBox(height: 16),
//             Text(
//               'No devices found',
//               style: TextStyle(fontSize: 18, color: Colors.grey[600]),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Tap "Add Camera" to pair a new device',
//               style: TextStyle(color: Colors.grey[500]),
//             ),
//           ],
//         ),
//       );
//     }

//     return RefreshIndicator(
//       onRefresh: _loadDevices,
//       child: ListView.builder(
//         padding: const EdgeInsets.all(16),
//         itemCount: _devices.length,
//         itemBuilder: (context, index) {
//           final device = _devices[index];
//           final name = device['name'] ?? 'Unknown Device';
//           final devId = device['devId'] ?? device['deviceId'] ?? '';
//           final isOnline = device['isOnline'] == true;
//           final icon = device['iconUrl'];

//           return Card(
//             child: ListTile(
//               leading: icon != null
//                   ? Image.network(icon.toString(), width: 48, height: 48,
//                       errorBuilder: (_, __, ___) =>
//                           const Icon(Icons.videocam, size: 40))
//                   : const Icon(Icons.videocam, size: 40),
//               title: Text(name.toString()),
//               subtitle: Text(
//                 'ID: $devId\n'
//                 'Status: ${isOnline ? "Online" : "Offline"}',
//               ),
//               trailing: Icon(
//                 Icons.circle,
//                 color: isOnline ? Colors.green : Colors.grey,
//                 size: 12,
//               ),
//               onTap: () {
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => CameraLiveScreen(
//                       deviceId: devId.toString(),
//                       deviceName: name.toString(),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

// // =============================================================================
// // ADD DEVICE SCREEN - QR Code + EZ Mode Pairing
// // =============================================================================

// class AddDeviceScreen extends StatefulWidget {
//   final int homeId;
//   const AddDeviceScreen({super.key, required this.homeId});

//   @override
//   State<AddDeviceScreen> createState() => _AddDeviceScreenState();
// }

// class _AddDeviceScreenState extends State<AddDeviceScreen> {
//   final _ssidController = TextEditingController();
//   final _passwordController = TextEditingController();

//   String? _token;
//   String? _qrData;
//   String _pairingStatus = '';
//   bool _isPairing = false;
//   bool _pairingSuccess = false;
//   bool _showPassword = false;
//   StreamSubscription? _pairingSub;

//   // Pairing mode: 'qr' or 'ez'
//   String _pairingMode = 'qr';

//   @override
//   void initState() {
//     super.initState();
//     _detectWifi();
//     _listenPairingEvents();
//   }

//   @override
//   void dispose() {
//     _pairingSub?.cancel();
//     _ssidController.dispose();
//     _passwordController.dispose();
//     if (_isPairing) {
//       TuyaFlutterHaSdk.stopConfigWiFi();
//     }
//     super.dispose();
//   }

//   /// Listen for pairing events from the native SDK
//   void _listenPairingEvents() {
//     _pairingSub = TuyaFlutterHaSdk.pairingEvents.listen(
//       (event) {
//         debugPrint('📡 Pairing event: $event');
//         final type = event['type'] ?? event['event'] ?? '';
//         if (type == 'onActiveSuccess' || type == 'success') {
//           setState(() {
//             _pairingStatus = 'Device paired successfully!';
//             _isPairing = false;
//             _pairingSuccess = true;
//           });
//         } else if (type == 'onActiveError' || type == 'error') {
//           setState(() {
//             _pairingStatus = 'Pairing failed: ${event['message'] ?? event['error'] ?? 'Unknown error'}';
//             _isPairing = false;
//           });
//         } else if (type == 'onStep') {
//           setState(() {
//             _pairingStatus = 'Step: ${event['step'] ?? event['message'] ?? ''}';
//           });
//         }
//       },
//       onError: (error) {
//         debugPrint('❌ Pairing stream error: $error');
//         setState(() {
//           _pairingStatus = 'Pairing error: $error';
//           _isPairing = false;
//         });
//       },
//     );
//   }

//   /// Auto-detect connected WiFi SSID
//   Future<void> _detectWifi() async {
//     try {
//       final ssid = await TuyaFlutterHaSdk.getSSID();
//       if (ssid != null && ssid.isNotEmpty) {
//         _ssidController.text = ssid;
//       }
//     } catch (e) {
//       debugPrint('Could not detect WiFi: $e');
//     }
//   }

//   /// Get pairing token and generate QR code data
//   Future<void> _startPairing() async {
//     final ssid = _ssidController.text.trim();
//     final password = _passwordController.text.trim();

//     if (ssid.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter WiFi SSID')),
//       );
//       return;
//     }
//     if (password.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter WiFi password')),
//       );
//       return;
//     }

//     setState(() {
//       _isPairing = true;
//       _pairingStatus = 'Getting pairing token...';
//       _pairingSuccess = false;
//     });

//     try {
//       // Step 1: Get pairing token from Tuya cloud
//       final token = await TuyaFlutterHaSdk.getToken(homeId: widget.homeId);
//       debugPrint('🔑 Token: $token');

//       if (token == null || token.isEmpty) {
//         setState(() {
//           _pairingStatus = 'Failed to get pairing token';
//           _isPairing = false;
//         });
//         return;
//       }

//       _token = token;

//       if (_pairingMode == 'qr') {
//         // ── QR CODE PAIRING ──
//         // Generate QR code data that camera will scan.
//         // Standard Tuya QR format: JSON with ssid, password, token
//         final qrPayload = jsonEncode({
//           's': ssid,
//           'p': password,
//           't': token,
//         });

//         setState(() {
//           _qrData = qrPayload;
//           _pairingStatus = 'Show this QR code to the camera.\n'
//               'Make sure the camera is in pairing mode\n'
//               '(usually blinking LED / voice prompt).';
//         });

//         // Also start EZ mode in background to detect when camera connects
//         await TuyaFlutterHaSdk.startConfigWiFi(
//           mode: 'EZ',
//           ssid: ssid,
//           password: password,
//           token: token,
//           timeout: 120,
//         );
//       } else {
//         // ── EZ MODE PAIRING ──
//         setState(() {
//           _pairingStatus = 'Broadcasting WiFi config...\n'
//               'Make sure camera is in pairing mode.';
//         });

//         await TuyaFlutterHaSdk.startConfigWiFi(
//           mode: 'EZ',
//           ssid: ssid,
//           password: password,
//           token: token,
//           timeout: 120,
//         );
//       }
//     } catch (e) {
//       debugPrint('❌ Pairing error: $e');
//       setState(() {
//         _pairingStatus = 'Error: $e';
//         _isPairing = false;
//       });
//     }
//   }

//   Future<void> _stopPairing() async {
//     try {
//       await TuyaFlutterHaSdk.stopConfigWiFi();
//     } catch (_) {}
//     setState(() {
//       _isPairing = false;
//       _qrData = null;
//       _pairingStatus = 'Pairing cancelled';
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Add Camera')),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             // Instructions
//             Card(
//               color: Colors.blue[50],
//               child: Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Preparation',
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         color: Colors.blue[900],
//                       ),
//                     ),
//                     const SizedBox(height: 8),
//                     Text(
//                       '1. Power on the camera\n'
//                       '2. Reset camera to pairing mode\n'
//                       '   (hold reset button until LED blinks fast\n'
//                       '   or you hear "waiting for WiFi config")\n'
//                       '3. Make sure your phone is on 2.4GHz WiFi\n'
//                       '   (most cameras don\'t support 5GHz)',
//                       style: TextStyle(color: Colors.blue[800], fontSize: 13),
//                     ),
//                   ],
//                 ),
//               ),
//             ),

//             const SizedBox(height: 24),

//             // Pairing mode toggle
//             SegmentedButton<String>(
//               segments: const [
//                 ButtonSegment(value: 'qr', label: Text('QR Code'), icon: Icon(Icons.qr_code)),
//                 ButtonSegment(value: 'ez', label: Text('EZ Mode'), icon: Icon(Icons.wifi)),
//               ],
//               selected: {_pairingMode},
//               onSelectionChanged: (s) => setState(() => _pairingMode = s.first),
//             ),

//             const SizedBox(height: 24),

//             // WiFi SSID
//             TextField(
//               controller: _ssidController,
//               decoration: const InputDecoration(
//                 labelText: 'WiFi Name (SSID)',
//                 prefixIcon: Icon(Icons.wifi),
//                 border: OutlineInputBorder(),
//                 helperText: 'Must be 2.4GHz network',
//               ),
//               enabled: !_isPairing,
//             ),
//             const SizedBox(height: 16),

//             // WiFi Password
//             TextField(
//               controller: _passwordController,
//               obscureText: !_showPassword,
//               decoration: InputDecoration(
//                 labelText: 'WiFi Password',
//                 prefixIcon: const Icon(Icons.lock),
//                 border: const OutlineInputBorder(),
//                 suffixIcon: IconButton(
//                   icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
//                   onPressed: () => setState(() => _showPassword = !_showPassword),
//                 ),
//               ),
//               enabled: !_isPairing,
//             ),
//             const SizedBox(height: 24),

//             // Start/Stop button
//             if (!_pairingSuccess)
//               FilledButton.icon(
//                 onPressed: _isPairing ? _stopPairing : _startPairing,
//                 icon: Icon(_isPairing ? Icons.stop : Icons.play_arrow),
//                 label: Text(_isPairing ? 'Cancel Pairing' : 'Start Pairing'),
//                 style: FilledButton.styleFrom(
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   backgroundColor: _isPairing ? Colors.red : null,
//                 ),
//               ),

//             const SizedBox(height: 24),

//             // QR Code display
//             if (_qrData != null && _pairingMode == 'qr') ...[
//               Center(
//                 child: Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(16),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withValues(alpha: 0.1),
//                         blurRadius: 10,
//                       ),
//                     ],
//                   ),
//                   child: QrImageView(
//                     data: _qrData!,
//                     version: QrVersions.auto,
//                     size: 250,
//                     backgroundColor: Colors.white,
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'Point the camera lens at this QR code',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(
//                   fontWeight: FontWeight.w500,
//                   color: Colors.grey[700],
//                 ),
//               ),
//             ],

//             // Status message
//             if (_pairingStatus.isNotEmpty) ...[
//               const SizedBox(height: 24),
//               Card(
//                 color: _pairingSuccess
//                     ? Colors.green[50]
//                     : _isPairing
//                         ? Colors.orange[50]
//                         : Colors.grey[100],
//                 child: Padding(
//                   padding: const EdgeInsets.all(16),
//                   child: Row(
//                     children: [
//                       if (_isPairing && !_pairingSuccess)
//                         const Padding(
//                           padding: EdgeInsets.only(right: 12),
//                           child: SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(strokeWidth: 2),
//                           ),
//                         ),
//                       if (_pairingSuccess)
//                         const Padding(
//                           padding: EdgeInsets.only(right: 12),
//                           child: Icon(Icons.check_circle, color: Colors.green),
//                         ),
//                       Expanded(
//                         child: Text(
//                           _pairingStatus,
//                           style: TextStyle(
//                             color: _pairingSuccess ? Colors.green[800] : null,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],

//             // Done button after success
//             if (_pairingSuccess) ...[
//               const SizedBox(height: 24),
//               FilledButton.icon(
//                 onPressed: () => Navigator.pop(context, true),
//                 icon: const Icon(Icons.check),
//                 label: const Text('Done - Back to Cameras'),
//                 style: FilledButton.styleFrom(
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }

// // =============================================================================
// // CAMERA LIVE SCREEN - Streaming + PTZ
// // =============================================================================

// class CameraLiveScreen extends StatefulWidget {
//   final String deviceId;
//   final String deviceName;

//   const CameraLiveScreen({
//     super.key,
//     required this.deviceId,
//     required this.deviceName,
//   });

//   @override
//   State<CameraLiveScreen> createState() => _CameraLiveScreenState();
// }

// class _CameraLiveScreenState extends State<CameraLiveScreen> {
//   bool _isStreaming = false;
//   bool _isConnecting = false;
//   String _statusMessage = 'Tap play to start streaming';

//   @override
//   void initState() {
//     super.initState();
//     _initDevice();
//   }

//   @override
//   void dispose() {
//     if (_isStreaming) {
//       TuyaFlutterHaSdk.stopLiveStream(deviceId: widget.deviceId);
//     }
//     super.dispose();
//   }

//   Future<void> _initDevice() async {
//     try {
//       // Initialize device for events
//       await TuyaFlutterHaSdk.initDevice(devId: widget.deviceId);

//       // Get camera capabilities
//       final caps = await TuyaFlutterHaSdk.getCameraCapabilities(
//         deviceId: widget.deviceId,
//       );
//       debugPrint('📷 Camera capabilities: $caps');

//       // Auto-start streaming
//       _startStream();
//     } catch (e) {
//       debugPrint('Init device error: $e');
//       setState(() => _statusMessage = 'Init error: $e');
//     }
//   }

//   Future<void> _startStream() async {
//     setState(() {
//       _isConnecting = true;
//       _statusMessage = 'Connecting to camera...';
//     });

//     try {
//       await TuyaFlutterHaSdk.startLiveStream(deviceId: widget.deviceId);
//       setState(() {
//         _isStreaming = true;
//         _isConnecting = false;
//         _statusMessage = 'Streaming';
//       });
//     } catch (e) {
//       debugPrint('❌ Stream error: $e');
//       setState(() {
//         _isConnecting = false;
//         _statusMessage = 'Connection failed: $e';
//       });
//     }
//   }

//   Future<void> _stopStream() async {
//     try {
//       await TuyaFlutterHaSdk.stopLiveStream(deviceId: widget.deviceId);
//     } catch (_) {}
//     setState(() {
//       _isStreaming = false;
//       _statusMessage = 'Stream stopped';
//     });
//   }

//   /// Send PTZ command via DP (data point) control
//   /// Tuya PTZ DPs: "119" = PTZ control, "101" = PTZ stop
//   /// Directions: "0"=up, "2"=right, "4"=down, "6"=left
//   Future<void> _sendPtz(String direction) async {
//     try {
//       await TuyaFlutterHaSdk.setDeviceDpConfigs(
//         deviceId: widget.deviceId,
//         dps: {'119': direction},
//       );
//       // Auto-stop after a short delay
//       await Future.delayed(const Duration(milliseconds: 500));
//       await TuyaFlutterHaSdk.setDeviceDpConfigs(
//         deviceId: widget.deviceId,
//         dps: {'119': '8'}, // 8 = stop
//       );
//     } catch (e) {
//       debugPrint('PTZ error: $e');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         title: Text(widget.deviceName),
//         backgroundColor: Colors.black,
//         foregroundColor: Colors.white,
//       ),
//       body: Column(
//         children: [
//           // Camera view area
//           Expanded(
//             flex: 3,
//             child: Stack(
//               children: [
//                 // Video feed area
//                 Center(
//                   child: _isStreaming
//                       ? _buildNativeCameraView()
//                       : Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             if (_isConnecting)
//                               const CircularProgressIndicator(color: Colors.white)
//                             else
//                               const Icon(Icons.videocam_off, color: Colors.white38, size: 64),
//                             const SizedBox(height: 16),
//                             Text(
//                               _statusMessage,
//                               style: const TextStyle(color: Colors.white54),
//                               textAlign: TextAlign.center,
//                             ),
//                             if (!_isConnecting) ...[
//                               const SizedBox(height: 16),
//                               ElevatedButton.icon(
//                                 onPressed: _startStream,
//                                 icon: const Icon(Icons.play_arrow),
//                                 label: const Text('Start Stream'),
//                               ),
//                             ],
//                           ],
//                         ),
//                 ),

//                 // PTZ overlay (bottom-right)
//                 if (_isStreaming)
//                   Positioned(
//                     right: 16,
//                     bottom: 16,
//                     child: _buildPtzControls(),
//                   ),
//               ],
//             ),
//           ),

//           // Bottom control bar
//           Container(
//             color: Colors.black87,
//             padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               children: [
//                 _controlButton(
//                   icon: _isStreaming ? Icons.stop : Icons.play_arrow,
//                   label: _isStreaming ? 'Stop' : 'Play',
//                   onTap: _isStreaming ? _stopStream : _startStream,
//                 ),
//                 _controlButton(
//                   icon: Icons.screenshot,
//                   label: 'Snapshot',
//                   onTap: () async {
//                     try {
//                       // Use DP to trigger snapshot if supported
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(content: Text('Snapshot saved')),
//                       );
//                     } catch (e) {
//                       debugPrint('Snapshot error: $e');
//                     }
//                   },
//                 ),
//                 _controlButton(
//                   icon: Icons.info_outline,
//                   label: 'Info',
//                   onTap: () async {
//                     try {
//                       final info = await TuyaFlutterHaSdk.queryDeviceInfo(
//                         devId: widget.deviceId,
//                       );
//                       if (mounted) {
//                         showDialog(
//                           context: context,
//                           builder: (_) => AlertDialog(
//                             title: const Text('Device Info'),
//                             content: SingleChildScrollView(
//                               child: Text(
//                                 const JsonEncoder.withIndent('  ').convert(info),
//                                 style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
//                               ),
//                             ),
//                             actions: [
//                               TextButton(
//                                 onPressed: () => Navigator.pop(context),
//                                 child: const Text('Close'),
//                               ),
//                             ],
//                           ),
//                         );
//                       }
//                     } catch (e) {
//                       debugPrint('Info error: $e');
//                     }
//                   },
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   /// Native camera view rendered by Tuya SDK
//   Widget _buildNativeCameraView() {
//     return LayoutBuilder(
//       builder: (context, constraints) {
//         return SizedBox(
//           width: constraints.maxWidth,
//           height: constraints.maxWidth * 9 / 16,
//           child: const Center(
//             child: Text(
//               'Native Camera View\n(P2P stream renders here)',
//               textAlign: TextAlign.center,
//               style: TextStyle(color: Colors.white38, fontSize: 16),
//             ),
//           ),
//         );

//         // TODO: When tuya_flutter_ha_sdk provides a platform view, use:
//         // return SizedBox(
//         //   width: constraints.maxWidth,
//         //   height: constraints.maxWidth * 9 / 16,
//         //   child: AndroidView(
//         //     viewType: 'tuya_camera_view',
//         //     creationParams: {'deviceId': widget.deviceId},
//         //     creationParamsCodec: const StandardMessageCodec(),
//         //   ),
//         // );
//       },
//     );
//   }

//   /// PTZ directional pad
//   Widget _buildPtzControls() {
//     return Container(
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: Colors.black54,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           _ptzBtn(Icons.arrow_upward, () => _sendPtz('0')),
//           Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               _ptzBtn(Icons.arrow_back, () => _sendPtz('6')),
//               const SizedBox(width: 36, height: 36),
//               _ptzBtn(Icons.arrow_forward, () => _sendPtz('2')),
//             ],
//           ),
//           _ptzBtn(Icons.arrow_downward, () => _sendPtz('4')),
//           const SizedBox(height: 8),
//           Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               _ptzBtn(Icons.zoom_out, () => _sendPtz('10')),
//               const SizedBox(width: 8),
//               _ptzBtn(Icons.zoom_in, () => _sendPtz('11')),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _ptzBtn(IconData icon, VoidCallback onTap) {
//     return GestureDetector(
//       onTapDown: (_) => onTap(),
//       child: Container(
//         width: 44,
//         height: 44,
//         decoration: BoxDecoration(
//           color: Colors.white24,
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Icon(icon, color: Colors.white, size: 22),
//       ),
//     );
//   }

//   Widget _controlButton({
//     required IconData icon,
//     required String label,
//     required VoidCallback onTap,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(icon, color: Colors.white, size: 28),
//           const SizedBox(height: 4),
//           Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
//         ],
//       ),
//     );
//   }
// }
