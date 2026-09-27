import 'dart:async';

/// Central Event Bus for transport-agnostic message distribution
class TransportEventBus {
  final _eventController = StreamController<TransportEvent>.broadcast();

  /// Stream of all hardware events emitted through the bus
  Stream<TransportEvent> get stream => _eventController.stream;

  /// Emit an event onto the bus
  void emit(TransportEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Close the bus stream controller
  void dispose() {
    _eventController.close();
  }
}

/// Generic event payload wrapping variable updates, commands, and telemetry
class TransportEvent {
  final String sourceId;
  final String key;
  final dynamic value;
  final DateTime timestamp;
  final bool isCritical;
  final int? sequenceNumber;

  TransportEvent({
    required this.sourceId,
    required this.key,
    required this.value,
    DateTime? timestamp,
    this.isCritical = false,
    this.sequenceNumber,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() =>
      'TransportEvent(source: $sourceId, $key: $value, critical: $isCritical, seq: $sequenceNumber)';
}
