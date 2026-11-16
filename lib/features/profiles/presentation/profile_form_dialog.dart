import 'package:flutter/material.dart';
import '../models/profile.dart';

/// Diálogo para crear/editar un perfil (nombre + placa + conexión).
/// Devuelve el [Profile] resultante (id vacío si es nuevo) o null si se cancela.
class ProfileFormDialog extends StatefulWidget {
  final Profile? initial;
  const ProfileFormDialog({super.key, this.initial});

  static Future<Profile?> show(BuildContext context, {Profile? initial}) {
    return showDialog<Profile>(
      context: context,
      builder: (_) => ProfileFormDialog(initial: initial),
    );
  }

  @override
  State<ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<ProfileFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _port; // serial: portName | ble: deviceName
  late final TextEditingController _baud;
  late final TextEditingController _host;
  late final TextEditingController _mqttPort;
  late final TextEditingController _topics;
  late BoardType _board;
  late TransportKind _transport;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    final c = p?.connection ?? const <String, dynamic>{};
    _name = TextEditingController(text: p?.name ?? '');
    _board = p?.board ?? BoardType.uno;
    _transport = p?.transport ?? TransportKind.serial;
    _port = TextEditingController(text: (c['portName'] ?? c['deviceName'] ?? '').toString());
    _baud = TextEditingController(text: (c['baudRate'] ?? 115200).toString());
    _host = TextEditingController(text: (c['host'] ?? '').toString());
    _mqttPort = TextEditingController(text: (c['port'] ?? 1883).toString());
    _topics = TextEditingController(text: ((c['subscribeTopics'] as List?) ?? const []).join(', '));
  }

  @override
  void dispose() {
    for (final c in [_name, _port, _baud, _host, _mqttPort, _topics]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Mapa con las mismas llaves que leen los HardwareTransport.
  Map<String, dynamic> _buildConnection() {
    switch (_transport) {
      case TransportKind.serial:
        return {
          'portName': _port.text.trim(),
          'baudRate': int.tryParse(_baud.text.trim()) ?? 115200,
        };
      case TransportKind.ble:
        return {'deviceName': _port.text.trim()};
      case TransportKind.mqtt:
        return {
          'host': _host.text.trim(),
          'port': int.tryParse(_mqttPort.text.trim()) ?? 1883,
          'subscribeTopics': _topics.text
              .split(',')
              .map((t) => t.trim())
              .where((t) => t.isNotEmpty)
              .toList(),
        };
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final base = widget.initial ?? const Profile(id: '', name: '');
    Navigator.pop(
      context,
      base.copyWith(
        name: _name.text.trim(),
        board: _board,
        transport: _transport,
        connection: _buildConnection(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Nuevo perfil' : 'Editar perfil'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre del perfil'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<BoardType>(
                initialValue: _board,
                decoration: const InputDecoration(labelText: 'Placa'),
                items: [
                  for (final b in BoardType.values) DropdownMenuItem(value: b, child: Text(b.label)),
                ],
                onChanged: (v) => setState(() => _board = v ?? _board),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TransportKind>(
                initialValue: _transport,
                decoration: const InputDecoration(labelText: 'Conexión'),
                items: [
                  for (final t in TransportKind.values)
                    DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (v) => setState(() => _transport = v ?? _transport),
              ),
              const SizedBox(height: 12),
              ..._connectionFields(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }

  List<Widget> _connectionFields() {
    switch (_transport) {
      case TransportKind.serial:
        return [
          TextFormField(
            controller: _port,
            decoration: const InputDecoration(
                labelText: 'Puerto (opcional)', hintText: 'COM3, /dev/ttyUSB0'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _baud,
            decoration: const InputDecoration(labelText: 'Baud rate'),
            keyboardType: TextInputType.number,
          ),
        ];
      case TransportKind.ble:
        return [
          TextFormField(
            controller: _port,
            decoration: const InputDecoration(labelText: 'Nombre del dispositivo BLE'),
          ),
        ];
      case TransportKind.mqtt:
        return [
          TextFormField(
            controller: _host,
            decoration: const InputDecoration(labelText: 'Host del broker'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _mqttPort,
            decoration: const InputDecoration(labelText: 'Puerto'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _topics,
            decoration: const InputDecoration(
                labelText: 'Topics (separados por coma)', hintText: 'nexa/temp, nexa/hum'),
          ),
        ];
    }
  }
}
