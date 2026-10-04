import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

/// Modal dialog for editing the properties and bindings of an existing widget
class WidgetConfigDialog extends StatefulWidget {
  final DashboardWidgetContract widgetData;

  const WidgetConfigDialog({super.key, required this.widgetData});

  static Future<Map<String, dynamic>?> show(BuildContext context, DashboardWidgetContract widgetData) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => WidgetConfigDialog(widgetData: widgetData),
    );
  }

  @override
  State<WidgetConfigDialog> createState() => _WidgetConfigDialogState();
}

class _WidgetConfigDialogState extends State<WidgetConfigDialog> {
  late TextEditingController _titleController;
  late Map<String, String> _bindings;
  late Map<String, dynamic> _config;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.widgetData.title);
    _bindings = Map.from(widget.widgetData.bindings);
    _config = Map.from(widget.widgetData.config);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _saveConfiguration() {
    Navigator.pop(context, {
      'title': _titleController.text,
      'bindings': _bindings,
      'config': _config,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.settings, color: Colors.blueAccent),
          const SizedBox(width: 8),
          Text('Configurar ${widget.widgetData.type}'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // General Settings
            const Text('General', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Título del Módulo',
                border: OutlineInputBorder(),
              ),
            ),
            const Divider(height: 32),

            // Bindings (Hardware Variables)
            const Text('Variables / Pines (Bindings)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            const SizedBox(height: 8),
            if (_bindings.isEmpty) const Text('Este módulo no tiene bindings configurables.', style: TextStyle(fontStyle: FontStyle.italic)),
            ..._bindings.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: TextFormField(
                  initialValue: entry.value,
                  decoration: InputDecoration(
                    labelText: entry.key,
                    border: const OutlineInputBorder(),
                    suffixIcon: const Icon(Icons.cable, size: 16),
                  ),
                  onChanged: (val) => _bindings[entry.key] = val,
                ),
              );
            }),
            const Divider(height: 32),

            // Specific Configuration Parameters
            const Text('Parámetros de Configuración', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            const SizedBox(height: 8),
            if (_config.isEmpty || (_config.length == 1 && _config.containsKey('position_overrides'))) 
              const Text('Sin configuraciones adicionales.', style: TextStyle(fontStyle: FontStyle.italic)),
            ..._config.entries.where((e) => e.key != 'position_overrides').map((entry) {
              
              // Handle Boolean Toggles
              if (entry.value is bool) {
                return SwitchListTile(
                  title: Text(entry.key),
                  value: entry.value as bool,
                  onChanged: (val) {
                    setState(() => _config[entry.key] = val);
                  },
                );
              }
              
              // Handle Numbers/Strings
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: TextFormField(
                  initialValue: entry.value.toString(),
                  decoration: InputDecoration(
                    labelText: entry.key,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: entry.value is num ? TextInputType.number : TextInputType.text,
                  onChanged: (val) {
                    if (entry.value is int) {
                      _config[entry.key] = int.tryParse(val) ?? entry.value;
                    } else if (entry.value is double) {
                      _config[entry.key] = double.tryParse(val) ?? entry.value;
                    } else {
                      _config[entry.key] = val;
                    }
                  },
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _saveConfiguration,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
          child: const Text('Guardar', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
