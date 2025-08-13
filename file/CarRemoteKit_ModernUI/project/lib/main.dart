import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';

void main() {
  runApp(const CarRemoteApp());
}

class CarRemoteApp extends StatelessWidget {
  const CarRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'CarRemoteKit',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          fontFamily: 'Roboto',
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('ar', ''),
        ],
        locale: const Locale('ar', ''),
        home: const HomePage(),
      ),
    );
  }
}

class AppState extends ChangeNotifier {
  String status = 'غير متصل';
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? cmdChar;
  BluetoothCharacteristic? statChar;

  // Simple state setters
  void setStatus(String s) { status = s; notifyListeners(); }
  void setDevice(BluetoothDevice? d) { connectedDevice = d; notifyListeners(); }
  void setChars(BluetoothCharacteristic? cmd, BluetoothCharacteristic? stat) { cmdChar = cmd; statChar = stat; notifyListeners(); }

  Future<void> sendCommand(String cmd, String pin) async {
    if (cmdChar == null) { setStatus('لا يوجد اتصال'); return; }
    final payload = '$cmd|$pin';
    try {
      await cmdChar!.write(payload.codeUnits, withoutResponse: true);
      setStatus('أرسل: $cmd');
    } catch (e) {
      setStatus('خطأ بالإرسال');
    }
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController pinController = TextEditingController(text: '8421');
  final LocalAuthentication auth = LocalAuthentication();
  final serviceUuid = Guid('b3d3f210-1e49-4a0f-9a2b-e34db3b1a999');
  final cmdUuid = Guid('b3d3f211-1e49-4a0f-9a2b-e34db3b1a999');
  final statUuid = Guid('b3d3f212-1e49-4a0f-9a2b-e34db3b1a999');
  StreamSubscription? scanSub;

  @override
  void dispose() {
    scanSub?.cancel();
    super.dispose();
  }

  Future<bool> tryBiometricAuth() async {
    try {
      bool canCheck = await auth.canCheckBiometrics || await auth.isDeviceSupported();
      if (!canCheck) return false;
      return await auth.authenticate(localizedReason: 'استخدم البصمة أو Face ID لتأكيد العملية', options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true));
    } catch (e) {
      return false;
    }
  }

  Future<void> scanAndConnect(BuildContext ctx) async {
    final appState = Provider.of<AppState>(context, listen: false);
    appState.setStatus('جارٍ البحث...');
    await FlutterBluePlus.startScan(withServices: [serviceUuid]);
    scanSub = FlutterBluePlus.onScanResults.listen((results) async {
      for (final r in results) {
        if (r.advertisementData.serviceUuids.contains(serviceUuid)) {
          await FlutterBluePlus.stopScan();
          scanSub?.cancel();
          appState.setStatus('يتصل...');
          final device = r.device;
          try {
            await device.connect();
            final services = await device.discoverServices();
            BluetoothCharacteristic? cmdC;
            BluetoothCharacteristic? statC;
            for (final s in services) {
              if (s.uuid == serviceUuid) {
                for (final c in s.characteristics) {
                  if (c.uuid == cmdUuid) cmdC = c;
                  if (c.uuid == statUuid) statC = c;
                }
              }
            }
            if (statC != null) {
              await statC.setNotifyValue(true);
              statC.onValueReceived.listen((v) {
                appState.setStatus(String.fromCharCodes(v));
              });
            }
            appState.setDevice(device);
            appState.setChars(cmdC, statC);
            appState.setStatus('متصل بـ ${device.name.isEmpty ? device.id.id : device.name}');
          } catch (e) {
            appState.setStatus('فشل الاتصال');
          }
          break;
        }
      }
    });
  }

  Future<void> performAction(String action) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final pin = pinController.text.trim();
    // Try biometric first
    bool ok = await tryBiometricAuth();
    if (!ok) {
      // fallback to PIN prompt dialog
      final confirmed = await showDialog<bool>(context: context, builder: (_) {
        final tc = TextEditingController();
        return AlertDialog(
          title: const Text('تأكيد'),
          content: TextField(controller: tc, decoration: const InputDecoration(labelText: 'أدخل PIN')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(context, tc.text.trim() == pin), child: const Text('تأكيد')),
          ],
        );
      });
      if (confirmed != true) return;
    }
    await appState.sendCommand(action, pin);
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          title: const Text('CarRemoteKit'),
          actions: [
            IconButton(onPressed: () => scanAndConnect(context), icon: const Icon(Icons.search)),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الحالة', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(appState.status, style: const TextStyle(fontSize: 16)),
                          ],
                        )),
                        const SizedBox(width: 12),
                        CircleAvatar(child: Icon(appState.connectedDevice == null ? Icons.car_crash : Icons.directions_car), radius: 28),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pinController,
                  decoration: const InputDecoration(labelText: 'PIN', border: OutlineInputBorder()),
                  obscureText: true,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: ElevatedButton.icon(
                      onPressed: () => performAction('LOCK'),
                      icon: const Icon(Icons.lock),
                      label: const Text('قفل'),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton.icon(
                      onPressed: () => performAction('UNLOCK'),
                      icon: const Icon(Icons.lock_open),
                      label: const Text('فتح'),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: OutlinedButton.icon(onPressed: () => performAction('RESET'), icon: const Icon(Icons.refresh), label: const Text('إعادة تعيين'))),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: () => scanAndConnect(context), child: const Text('بحث والاتصال'))),
                  ],
                ),
                const Spacer(),
                Text('تصميم عصري • آمن • للاستخدام القانوني فقط', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          ),
        ),
      ),
    );
  }
}