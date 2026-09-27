/// Type of payload contained in a hardware data frame
enum DataFrameType {
  telemetry,  // Normal sensor data (no ACK required)
  command,    // Action or command sent to device
  ack,        // Acknowledgment received for a critical command
}

/// Parsed hardware data frame representation
class DataFrame {
  final String deviceId;
  final DataFrameType type;
  final Map<String, dynamic> data;
  final bool isCritical;
  final int? sequenceNumber;
  final DateTime timestamp;

  DataFrame({
    required this.deviceId,
    required this.type,
    required this.data,
    this.isCritical = false,
    this.sequenceNumber,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() =>
      'DataFrame(device: $deviceId, type: $type, isCritical: $isCritical, seq: $sequenceNumber, data: $data)';
}
