import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

class ButtonToggleWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'button_toggle';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  final Function(bool isPressed)? onPressed;

  ButtonToggleWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
    this.onPressed,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final bool isToggle = config['is_toggle'] as bool? ?? false;
    final String bindingKey = bindings['state'] ?? 'toggle_val';
    final bool currentState = (currentVariables[bindingKey] as bool?) ?? false;

    return SizedBox.expand(
      child: Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            isToggle
                ? Switch(
                    value: currentState,
                    onChanged: (val) => onPressed?.call(val),
                  )
                : ElevatedButton(
                    onPressed: () => onPressed?.call(true),
                    child: const Text('TRIGGER'),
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
