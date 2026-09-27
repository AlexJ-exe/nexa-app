import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import '../../core/transport/hardware_transport.dart';

/// Serial Port implementation of HardwareTransport for Desktop (Windows/macOS/Linux)
class SerialTransport implements HardwareTransport {
  SerialPort? _port;
  SerialPortReader? _reader;
  TransportState _state = TransportState.disconnected;

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<dynamic>.broadcast();

  @override
  String get transportId => 'serial';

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

  /// Get list of available serial port names on the system
  static List<String> getAvailablePorts() {
    return SerialPort.availablePorts;
  }

  @override
  Future<bool> connect(Map<String, dynamic> config) async {
    final String portName = config['portName'] ?? '';
    final int baudRate = config['baudRate'] ?? 115200;

    if (portName.isEmpty) return false;

    _updateState(TransportState.connecting);

    try {
      _port = SerialPort(portName);
      if (!_port!.openReadWrite()) {
        _updateState(TransportState.error);
        return false;
      }

      final configObj = _port!.config;
      configObj.baudRate = baudRate;
      configObj.bits = 8;
      configObj.stopBits = 1;
      configObj.parity = SerialPortParity.none;
      _port!.config = configObj;

      _reader = SerialPortReader(_port!);
      _reader!.stream.listen((Uint8List bytes) {
        final text = String.fromCharCodes(bytes);
        _dataController.add(text);
      });

      _updateState(TransportState.connected);
      return true;
    } catch (_) {
      _updateState(TransportState.error);
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    _reader?.close();
    if (_port != null && _port!.isOpen) {
      _port!.close();
    }
    _updateState(TransportState.disconnected);
  }

  @override
  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber}) async {
    if (_state != TransportState.connected || _port == null || !_port!.isOpen) return false;

    try {
      final String text = payload.toString();
      final Uint8List bytes = Uint8List.fromList(text.codeUnits);
      final bytesWritten = _port!.write(bytes);
      return bytesWritten == bytes.length;
    } catch (_) {
      return false;
    }
  }
}
