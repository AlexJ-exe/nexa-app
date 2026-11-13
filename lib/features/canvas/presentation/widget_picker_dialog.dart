import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/widgets/widget_contract.dart';
import '../../../core/widgets/widget_registry.dart';

/// Modal dialog for picking and instantiating a new widget from WidgetRegistry
class WidgetPickerDialog extends StatelessWidget {
  const WidgetPickerDialog({super.key});

  static Future<DashboardWidgetContract?> show(BuildContext context) {
    return showModalBottomSheet<DashboardWidgetContract>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const WidgetPickerDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registry = getIt<WidgetRegistry>();
    final types = registry.getRegisteredTypes();

    final Map<String, Map<String, dynamic>> widgetInfo = {
      'joystick_2d': {
        'name': 'Joystick Virtual 2D',
        'desc': 'Mando de movimiento para motores/servos.',
        'icon': Icons.gamepad,
      },
      'button_toggle': {
        'name': 'Botón / Toggle Switch',
        'desc': 'Interruptor ON/OFF o pulsador momentáneo.',
        'icon': Icons.toggle_on,
      },
      'slider_dial': {
        'name': 'Slider / Perilla',
        'desc': 'Ajuste de parámetros continuos (PWM, velocidad).',
        'icon': Icons.tune,
      },

      'realtime_chart': {
        'name': 'Gráfica en Tiempo Real',
        'desc': 'Series temporales de alta velocidad.',
        'icon': Icons.show_chart,
      },

      'rpm_gauge': {
        'name': 'Tacómetro Analógico(RPM)',
        'desc': 'Indicador circular de aguja con zona roja.',
        'icon': Icons.speed,
      },

      'serial_terminal': {
        'name': 'Terminal Serial',
        'desc': 'Consola de monitoreo RX y envío de comandos TX.',
        'icon': Icons.terminal,
      },
    };

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Agregar Módulo al Dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: types.length,
              itemBuilder: (context, index) {
                final type = types[index];
                final info = widgetInfo[type] ?? {
                  'name': type,
                  'desc': 'Módulo personalizado',
                  'icon': Icons.widgets,
                };

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: Icon(info['icon'] as IconData, color: Colors.blueAccent),
                    title: Text(info['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(info['desc'] as String),
                    trailing: const Icon(Icons.add_circle_outline, color: Colors.blueAccent),
                    onTap: () {
                      final newWidget = registry.createFromJson({
                        'id': 'widget_${DateTime.now().millisecondsSinceEpoch}',
                        'type': type,
                        'title': info['name'] as String,
                        'position': {'x': 0, 'y': 0, 'width': 4, 'height': 4},
                        'bindings': {},
                        'config': {},
                      });
                      Navigator.pop(context, newWidget);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
