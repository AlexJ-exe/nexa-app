import '../models/data_frame.dart';

/// Parser and Serializer for Lightweight KV/CSV Protocol (e.g. Arduino UNO/Nano)
class KvParser {
  /// Parse incoming raw text line into a [DataFrame]
  static DataFrame? parse(String rawText, {String deviceId = 'kv_device'}) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return null;

    // Check for ACK frame: ACK:SEQ (e.g. ACK:42)
    if (trimmed.startsWith('ACK:')) {
      final parts = trimmed.split(':');
      if (parts.length >= 2) {
        final seq = int.tryParse(parts[1]);
        return DataFrame(
          deviceId: deviceId,
          type: DataFrameType.ack,
          data: {'status': 'ACK'},
          sequenceNumber: seq,
        );
      }
    }

    // Check for Critical Command or Alert: !COMMAND:TARGET:SEQ
    if (trimmed.startsWith('!')) {
      final parts = trimmed.substring(1).split(':');
      if (parts.length >= 3) {
        final cmd = parts[0];
        final target = parts[1];
        final seq = int.tryParse(parts[2]);
        return DataFrame(
          deviceId: deviceId,
          type: DataFrameType.command,
          isCritical: true,
          sequenceNumber: seq,
          data: {'cmd': cmd, 'target': target},
        );
      }
    }

    // Normal Telemetry: KEY:VALUE (e.g. JOY_X:128)
    final parts = trimmed.split(':');
    if (parts.length == 2) {
      final key = parts[0].trim();
      final rawVal = parts[1].trim();
      dynamic parsedVal = num.tryParse(rawVal) ?? rawVal;
      if (rawVal.toLowerCase() == 'true') parsedVal = true;
      if (rawVal.toLowerCase() == 'false') parsedVal = false;

      return DataFrame(
        deviceId: deviceId,
        type: DataFrameType.telemetry,
        data: {key: parsedVal},
      );
    }

    return null;
  }

  /// Serialize outgoing data into a KV string
  static String serializeTelemetry(String key, dynamic value) {
    return '$key:$value\n';
  }

  /// Serialize critical command with sequence number into KV string format: !CMD:TARGET:SEQ
  static String serializeCriticalCommand(String command, String target, int sequenceNumber) {
    // Sequence numbers mod 256 for 1-byte representation (e.g. 042)
    final seqFormatted = (sequenceNumber % 256).toString().padLeft(3, '0');
    return '!$command:$target:$seqFormatted\n';
  }

  /// Serialize ACK response for KV protocol
  static String serializeAck(int sequenceNumber) {
    final seqFormatted = (sequenceNumber % 256).toString().padLeft(3, '0');
    return 'ACK:$seqFormatted\n';
  }
}
