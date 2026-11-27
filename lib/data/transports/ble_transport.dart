import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/transport/hardware_transport.dart';

class BleTransport implements HardwareTransport {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _txCharacteristic;
  BluetoothCharacteristic? _rxCharacteristic;

  TransportState _state = TransportState.disconnected;
  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<dynamic>.broadcast();

  // Known UART service UUIDs (like HC-08, HM-10, Nordic UART)
  final List<String> _uartServiceUuids = [
    "0000ffe0-0000-1000-8000-00805f9b34fb", // HM-10 / HC-08 (often used for Arduino BLE)
    "6e400001-b5a3-f393-e0a9-e50e24dcca9e", // Nordic UART
  ];

  @override
  String get transportId => 'ble';

  @override
  TransportState get state => _state;

  @override
  Stream<TransportState> get stateStream => _stateController.stream;

  @override
  Stream<dynamic> get dataStream => _dataController.stream;

  void _updateState(TransportState newState) {
    _state = newState;
    _stateController.add(_state);
  }

  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
    
    // In Android 11 and below, bluetoothScan/Connect might be ignored, and location is required.
    // In Android 12+, bluetoothScan/Connect are required, and location is optional.
    return statuses[Permission.bluetoothScan]?.isGranted == true || 
           statuses[Permission.location]?.isGranted == true;
  }

  @override
  Future<bool> connect(Map<String, dynamic> config) async {
    final String deviceName = config['deviceName'] ?? '';
    if (deviceName.isEmpty) return false;

    _updateState(TransportState.connecting);

    bool hasPerms = await _requestPermissions();
    if (!hasPerms) {
      _updateState(TransportState.error);
      return false;
    }

    try {
      // 1. Scan for device
      BluetoothDevice? targetDevice;
      
      // Start scanning
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));
      
      // Listen to scan results
      final subscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult r in results) {
          if (r.device.advName == deviceName || r.device.platformName == deviceName) {
            targetDevice = r.device;
            FlutterBluePlus.stopScan();
            break;
          }
        }
      });

      // Wait for scan to finish
      await Future.delayed(const Duration(seconds: 5));
      subscription.cancel();

      if (targetDevice == null) {
        _updateState(TransportState.error);
        return false;
      }

      _device = targetDevice;

      // 2. Connect
      await _device!.connect(autoConnect: false);
      
      // Listen to connection state
      _device!.connectionState.listen((BluetoothConnectionState state) {
        if (state == BluetoothConnectionState.disconnected) {
          _updateState(TransportState.disconnected);
        }
      });

      // 3. Discover Services
      List<BluetoothService> services = await _device!.discoverServices();
      bool foundUart = false;

      for (BluetoothService service in services) {
        if (_uartServiceUuids.contains(service.uuid.toString().toLowerCase())) {
          foundUart = true;
          for (BluetoothCharacteristic c in service.characteristics) {
            if (c.properties.write || c.properties.writeWithoutResponse) {
              _txCharacteristic = c;
            }
            if (c.properties.notify || c.properties.read) {
              _rxCharacteristic = c;
            }
          }
        }
      }

      if (_txCharacteristic != null) {
        if (_rxCharacteristic != null && _rxCharacteristic!.properties.notify) {
          await _rxCharacteristic!.setNotifyValue(true);
          _rxCharacteristic!.lastValueStream.listen((value) {
            if (value.isNotEmpty) {
              _dataController.add(String.fromCharCodes(value));
            }
          });
        }
        _updateState(TransportState.connected);
        return true;
      } else {
        await disconnect();
        return false;
      }
    } catch (e) {
      _updateState(TransportState.error);
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    if (_device != null) {
      await _device!.disconnect();
    }
    _txCharacteristic = null;
    _rxCharacteristic = null;
    _updateState(TransportState.disconnected);
  }

  @override
  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber}) async {
    if (_state != TransportState.connected || _txCharacteristic == null) return false;

    try {
      final String text = payload.toString();
      final List<int> bytes = text.codeUnits;
      await _txCharacteristic!.write(bytes, withoutResponse: _txCharacteristic!.properties.writeWithoutResponse);
      return true;
    } catch (e) {
      return false;
    }
  }
}
