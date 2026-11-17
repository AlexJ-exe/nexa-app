import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/transport/hardware_transport.dart';

/// Modal dialog for configuring and establishing MQTT / Serial connections
class ConnectionSettingsDialog extends StatefulWidget {
  const ConnectionSettingsDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false, // Force user to close it explicitly
      builder: (_) => const ConnectionSettingsDialog(),
    );
  }

  @override
  State<ConnectionSettingsDialog> createState() => _ConnectionSettingsDialogState();
}

class _ConnectionSettingsDialogState extends State<ConnectionSettingsDialog> {
  final _brokerController = TextEditingController(text: 'test.mosquitto.org');
  final _portController = TextEditingController(text: '1883');
  final _clientIdController = TextEditingController(text: 'nexa_flutter_app_${DateTime.now().millisecondsSinceEpoch}');
  
  bool _isConnecting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _brokerController.dispose();
    _portController.dispose();
    _clientIdController.dispose();
    super.dispose();
  }

  Future<void> _connectToMqtt() async {
    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
      
      final config = {
        'host': _brokerController.text.trim(),
        'port': int.tryParse(_portController.text.trim()) ?? 1883,
        'clientId': _clientIdController.text.trim(),
        'useTls': false,
        'subscribeTopics': [
          'nexa/esp32_node_01/telemetry',
          'nexa/arduino_uno/telemetry',
          'nexa/esp32_node_01/ack',
          'nexa/arduino_uno/ack'
        ],
      };

      final bool success = await mqtt.connect(config); 

      if (success) {
        if (mounted) Navigator.pop(context); // Close dialog on success
      } else {
        setState(() => _errorMessage = 'Fallo de conexión al Broker.');
      }
    } catch (e) {
      setState(() => _errorMessage = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.wifi_tethering, color: Colors.blueAccent),
          SizedBox(width: 8),
          Text('Conexión de Hardware'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Configuración MQTT',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _brokerController,
              decoration: const InputDecoration(
                labelText: 'Broker Host',
                hintText: 'Ej. test.mosquitto.org',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.cloud_queue),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Puerto',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _clientIdController,
                    decoration: const InputDecoration(
                      labelText: 'Client ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withAlpha(40),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isConnecting ? null : () => Navigator.pop(context),
          child: const Text('Cerrar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: _isConnecting ? null : _connectToMqtt,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
          icon: _isConnecting 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.link, color: Colors.white),
          label: Text(_isConnecting ? 'Conectando...' : 'Conectar', style: const TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
