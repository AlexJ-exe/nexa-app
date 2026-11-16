import 'dart:async';

class TransportEventBus {
  final _eventController = StreamController<TransportEvent>.broadcast();

  Stream<TransportEvent> get stream => _eventController.stream;

  void emit(TransportEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  void dispose() {
    _eventController.close();
  }
}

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
