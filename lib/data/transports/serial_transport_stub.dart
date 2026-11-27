import 'dart:async';
import '../../core/transport/hardware_transport.dart';

/// Stub Serial Port implementation for Web (where dart:ffi is not available)
class SerialTransport implements HardwareTransport {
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

  static List<String> getAvailablePorts() {
    return []; // Not supported on web
  }

  @override
  Future<bool> connect(Map<String, dynamic> config) async {
    // Not supported on web
    return false;
  }

  @override
  Future<void> disconnect() async {
    _state = TransportState.disconnected;
    _stateController.add(_state);
  }

  @override
  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber}) async {
    return false;
  }
}
