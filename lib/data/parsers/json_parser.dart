import 'dart:convert';
import '../models/data_frame.dart';

/// Parser and Serializer for JSON-RPC / Structured JSON Protocol (ESP32 / Raspberry Pi / MQTT)
class JsonParser {
  /// Parse incoming JSON string into a [DataFrame]
  static DataFrame? parse(String jsonText, {String fallbackDeviceId = 'esp32_device'}) {
    try {
      final Map<String, dynamic> map = json.decode(jsonText);
      final deviceId = map['device_id']?.toString() ?? fallbackDeviceId;

      // ACK frame
      if (map.containsKey('ack')) {
        final seq = map['ack'] is int ? map['ack'] as int : int.tryParse(map['ack'].toString());
        return DataFrame(
          deviceId: deviceId,
          type: DataFrameType.ack,
          data: {'status': map['status'] ?? 'ok'},
          sequenceNumber: seq,
        );
      }

      // Critical Command frame
      if (map.containsKey('seq') && map.containsKey('cmd')) {
        return DataFrame(
          deviceId: deviceId,
          type: DataFrameType.command,
          isCritical: true,
          sequenceNumber: map['seq'] is int ? map['seq'] as int : int.tryParse(map['seq'].toString()),
          data: {
            'cmd': map['cmd'],
            'target': map['target'],
            if (map.containsKey('value')) 'value': map['value'],
          },
        );
      }

      // Telemetry frame
      if (map.containsKey('data') && map['data'] is Map<String, dynamic>) {
        return DataFrame(
          deviceId: deviceId,
          type: DataFrameType.telemetry,
          data: Map<String, dynamic>.from(map['data']),
        );
      }

      // Fallback: entire map as telemetry data
      return DataFrame(
        deviceId: deviceId,
        type: DataFrameType.telemetry,
        data: map,
      );
    } catch (_) {
      return null;
    }
  }

  /// Serialize structured telemetry to JSON string
  static String serializeTelemetry(String deviceId, Map<String, dynamic> data) {
    final map = {
      'device_id': deviceId,
      'timestamp': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'data': data,
    };
    return json.encode(map);
  }

  /// Serialize critical command to JSON string
  static String serializeCriticalCommand({
    required String deviceId,
    required int sequenceNumber,
    required String command,
    required String target,
    dynamic value,
  }) {
    final map = {
      'device_id': deviceId,
      'seq': sequenceNumber,
      'cmd': command,
      'target': target,
      if (value != null) 'value': value,
    };
    return json.encode(map);
  }

  /// Serialize ACK response to JSON string
  static String serializeAck(String deviceId, int sequenceNumber) {
    final map = {
      'device_id': deviceId,
      'ack': sequenceNumber,
      'status': 'ok',
    };
    return json.encode(map);
  }
}
