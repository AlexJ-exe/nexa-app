import 'dart:async';

/// Connection states for transport protocols
enum TransportState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

/// Abstract contract for all hardware communication transports (MQTT, BLE, Serial, WebSockets)
abstract class HardwareTransport {
  /// Unique identifier of the transport type (e.g. 'mqtt', 'ble', 'usb_serial')
  String get transportId;

  /// Current connection state
  TransportState get state;

  /// Stream of connection state updates
  Stream<TransportState> get stateStream;

  /// Stream of incoming raw or parsed data frames
  Stream<dynamic> get dataStream;

  /// Connect to the specified hardware device or broker configuration
  Future<bool> connect(Map<String, dynamic> config);

  /// Disconnect from the current device or broker
  Future<void> disconnect();

  /// Send a payload (String or List<int>) to the target device
  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber});
}
