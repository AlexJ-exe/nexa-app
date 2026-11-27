import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/transport/hardware_transport.dart';
import '../../profiles/models/profile.dart';

/// Modal dialog for configuring and establishing hardware connections (MQTT, Serial, BLE)
class ConnectionSettingsDialog extends StatefulWidget {
  final Profile profile;
  
  const ConnectionSettingsDialog({super.key, required this.profile});

  static Future<void> show(BuildContext context, Profile profile) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConnectionSettingsDialog(profile: profile),
    );
  }

  @override
  State<ConnectionSettingsDialog> createState() => _ConnectionSettingsDialogState();
}

class _ConnectionSettingsDialogState extends State<ConnectionSettingsDialog> {
  final _brokerController = TextEditingController(text: 'test.mosquitto.org');
  final _portController = TextEditingController(text: '1883');
  final _clientIdController = TextEditingController(text: 'nexa_flutter_app_${DateTime.now().millisecondsSinceEpoch}');
  final _bleDeviceController = TextEditingController(text: 'Sparki');
  
  bool _isConnecting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Pre-fill connection data based on the profile
    if (widget.profile.transport == TransportKind.ble) {
       _bleDeviceController.text = widget.profile.connection['deviceName'] ?? 'Sparki';
    } else if (widget.profile.transport == TransportKind.mqtt) {
       _brokerController.text = widget.profile.connection['host'] ?? 'test.mosquitto.org';
       _portController.text = (widget.profile.connection['port'] ?? 1883).toString();
    }
  }

  @override
  void dispose() {
    _brokerController.dispose();
    _portController.dispose();
    _clientIdController.dispose();
    _bleDeviceController.dispose();
    super.dispose();
  }

  Future<void> _connectToHardware() async {
    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      bool success = false;

      if (widget.profile.transport == TransportKind.ble) {
         final ble = getIt<HardwareTransport>(instanceName: 'ble');
         success = await ble.connect({
           'deviceName': _bleDeviceController.text.trim(),
         });
      } else if (widget.profile.transport == TransportKind.mqtt) {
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
        success = await mqtt.connect(config); 
      } else {
        setState(() => _errorMessage = 'Transporte ${widget.profile.transport.label} no implementado en UI todavía.');
        setState(() => _isConnecting = false);
        return;
      }

      if (success) {
        if (mounted) Navigator.pop(context); // Close dialog on success
      } else {
        setState(() => _errorMessage = 'Fallo al conectar con el dispositivo.');
      }
    } catch (e) {
      setState(() => _errorMessage = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBle = widget.profile.transport == TransportKind.ble;

    return AlertDialog(
      title: Row(
        children: [
          Icon(isBle ? Icons.bluetooth : Icons.wifi_tethering, color: Colors.blueAccent),
          const SizedBox(width: 8),
          const Text('Conexión de Hardware'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isBle ? 'Configuración Bluetooth (BLE)' : 'Configuración MQTT',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent),
            ),
            const SizedBox(height: 12),
            
            if (isBle) ...[
              const Text('Asegúrate de que el módulo Bluetooth del robot esté encendido y emparejado (opcional). Nexa buscará un dispositivo con este nombre exacto:', 
                 style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 12),
              TextField(
                controller: _bleDeviceController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Dispositivo BLE',
                  hintText: 'Ej. Sparki',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.bluetooth_searching),
                ),
              ),
            ] else ...[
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
            ],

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
          onPressed: _isConnecting ? null : _connectToHardware,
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
