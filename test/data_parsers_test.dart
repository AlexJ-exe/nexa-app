import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/data/models/data_frame.dart';
import 'package:nexa/data/parsers/kv_parser.dart';
import 'package:nexa/data/parsers/json_parser.dart';

void main() {
  group('KV Parser Tests', () {
    test('Parse standard telemetry', () {
      final frame = KvParser.parse('JOY_X:128');
      expect(frame, isNotNull);
      expect(frame!.type, equals(DataFrameType.telemetry));
      expect(frame.data['JOY_X'], equals(128));
    });

    test('Parse critical command', () {
      final frame = KvParser.parse('!CUT_POWER:1:042');
      expect(frame, isNotNull);
      expect(frame!.isCritical, isTrue);
      expect(frame.sequenceNumber, equals(42));
      expect(frame.data['cmd'], equals('CUT_POWER'));
      expect(frame.data['target'], equals('1'));
    });

    test('Parse ACK frame', () {
      final frame = KvParser.parse('ACK:042');
      expect(frame, isNotNull);
      expect(frame!.type, equals(DataFrameType.ack));
      expect(frame.sequenceNumber, equals(42));
    });

    test('Serialize critical command', () {
      final text = KvParser.serializeCriticalCommand('CUT_POWER', '1', 42);
      expect(text, equals('!CUT_POWER:1:042\n'));
    });
  });

  group('JSON Parser Tests', () {
    test('Parse structured JSON telemetry', () {
      const jsonStr = '{"device_id": "esp32_node_01", "timestamp": 1000, "data": {"temp": 24.5}}';
      final frame = JsonParser.parse(jsonStr);
      expect(frame, isNotNull);
      expect(frame!.deviceId, equals('esp32_node_01'));
      expect(frame.data['temp'], equals(24.5));
    });

    test('Parse critical JSON command', () {
      const jsonStr = '{"device_id": "esp32_node_01", "seq": 1042, "cmd": "CUT_POWER", "target": "relay_1"}';
      final frame = JsonParser.parse(jsonStr);
      expect(frame, isNotNull);
      expect(frame!.isCritical, isTrue);
      expect(frame.sequenceNumber, equals(1042));
      expect(frame.data['cmd'], equals('CUT_POWER'));
    });

    test('Parse JSON ACK', () {
      const jsonStr = '{"device_id": "esp32_node_01", "ack": 1042, "status": "ok"}';
      final frame = JsonParser.parse(jsonStr);
      expect(frame, isNotNull);
      expect(frame!.type, equals(DataFrameType.ack));
      expect(frame.sequenceNumber, equals(1042));
    });
  });
}
