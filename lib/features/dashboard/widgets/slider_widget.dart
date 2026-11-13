import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

class SliderWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'slider_dial';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  final Function(double value)? onChanged;

  SliderWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
    this.onChanged,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final double min = (config['min'] as num?)?.toDouble() ?? 0.0;
    final double max = (config['max'] as num?)?.toDouble() ?? 255.0;
    final String bindingKey = bindings['value_output'] ?? 'slider_val';
    final double currentValue = ((currentVariables[bindingKey] as num?)?.toDouble() ?? min).clamp(min, max);

    return SizedBox.expand(
      child: Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(currentValue.toStringAsFixed(1), style: const TextStyle(fontSize: 18, color: Colors.blueAccent)),
            Slider(
              min: min,
              max: max,
              value: currentValue,
              onChanged: (val) => onChanged?.call(val),
            ),
          ],
        ),
      ),
    ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'title': title,
        'position': position.toJson(),
        'bindings': bindings,
        'config': config,
      };
}
