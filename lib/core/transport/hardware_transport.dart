import 'dart:async';

enum TransportState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

abstract class HardwareTransport {
  String get transportId;

  TransportState get state;

  Stream<TransportState> get stateStream;

  Stream<dynamic> get dataStream;

  Future<bool> connect(Map<String, dynamic> config);

  Future<void> disconnect();

  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber});
}
