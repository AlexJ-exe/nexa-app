import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../../core/transport/hardware_transport.dart';

/// MQTT implementation of HardwareTransport (supports TCP, TLS and WebSockets)
class MqttTransport implements HardwareTransport {
  MqttServerClient? _client;
  TransportState _state = TransportState.disconnected;

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<dynamic>.broadcast();

  @override
  String get transportId => 'mqtt';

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

  @override
  Future<bool> connect(Map<String, dynamic> config) async {
    final String host = config['host'] ?? 'test.mosquitto.org';
    final int port = config['port'] ?? 1883;
    final String clientId = config['clientId'] ?? 'nexa_client_${DateTime.now().millisecondsSinceEpoch}';
    final bool useTls = config['useTls'] ?? false;

    _client = MqttServerClient(host, clientId);
    _client!.port = port;
    _client!.secure = useTls;
    _client!.keepAlivePeriod = 30;
    _client!.onDisconnected = _onDisconnected;
    _client!.onConnected = _onConnected;

    _updateState(TransportState.connecting);

    try {
      final connMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
          .withWillQos(MqttQos.atLeastOnce);
      _client!.connectionMessage = connMessage;

      await _client!.connect(config['username'], config['password']);

      if (_client!.connectionStatus?.state == MqttConnectionState.connected) {
        _listenToIncomingMessages();

        // Subscribe to configured topics
        if (config.containsKey('subscribeTopics') && config['subscribeTopics'] is List) {
          for (final topic in config['subscribeTopics']) {
            _client!.subscribe(topic, MqttQos.atLeastOnce);
          }
        }
        return true;
      } else {
        _updateState(TransportState.error);
        return false;
      }
    } catch (_) {
      _updateState(TransportState.error);
      return false;
    }
  }

  void _listenToIncomingMessages() {
    _client!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
      for (final msg in messages) {
        final recMsg = msg.payload as MqttPublishMessage;
        final payload = MqttPublishPayload.bytesToStringAsString(recMsg.payload.message);
        _dataController.add({
          'topic': msg.topic,
          'payload': payload,
        });
      }
    });
  }

  void _onConnected() {
    _updateState(TransportState.connected);
  }

  void _onDisconnected() {
    _updateState(TransportState.disconnected);
  }

  @override
  Future<void> disconnect() async {
    _client!.disconnect();
    _updateState(TransportState.disconnected);
  }

  @override
  Future<bool> send(dynamic payload, {bool critical = false, int? sequenceNumber}) async {
    if (_state != TransportState.connected || _client == null) return false;

    final String topic = payload is Map && payload.containsKey('topic')
        ? payload['topic']
        : 'nexa/commands';
    final String message = payload is Map && payload.containsKey('payload')
        ? payload['payload']
        : payload.toString();

    final builder = MqttClientPayloadBuilder();
    builder.addString(message);

    _client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    return true;
  }
}
