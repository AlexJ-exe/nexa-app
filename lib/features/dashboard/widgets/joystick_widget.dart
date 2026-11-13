import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

class JoystickWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'joystick_2d';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  final Function(double x, double y)? onChanged;

  JoystickWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
    this.onChanged,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final returnToCenter = config['return_to_center'] as bool? ?? true;

    return SizedBox.expand(
      child: Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final radius = constraints.biggest.shortestSide / 2 - 10;
                  return _JoystickArea(
                    radius: radius,
                    returnToCenter: returnToCenter,
                    onChanged: onChanged,
                  );
                },
              ),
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

class _JoystickArea extends StatefulWidget {
  final double radius;
  final bool returnToCenter;
  final Function(double x, double y)? onChanged;

  const _JoystickArea({
    required this.radius,
    required this.returnToCenter,
    this.onChanged,
  });

  @override
  State<_JoystickArea> createState() => _JoystickAreaState();
}

class _JoystickAreaState extends State<_JoystickArea> {
  Offset _dragPosition = Offset.zero;

  void _updatePosition(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = localPosition - center;
    final distance = delta.distance;

    final clampedDelta = distance > widget.radius
        ? Offset.fromDirection(delta.direction, widget.radius)
        : delta;

    setState(() {
      _dragPosition = clampedDelta;
    });

    final normalizedX = clampedDelta.dx / widget.radius;
    final normalizedY = -clampedDelta.dy / widget.radius; // Y inverted for intuitive controls
    widget.onChanged?.call(normalizedX, normalizedY);
  }

  void _onPanEnd() {
    if (widget.returnToCenter) {
      setState(() {
        _dragPosition = Offset.zero;
      });
      widget.onChanged?.call(0.0, 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) => _updatePosition(details.localPosition, Size(widget.radius * 2, widget.radius * 2)),
      onPanEnd: (_) => _onPanEnd(),
      child: Center(
        child: Container(
          width: widget.radius * 2,
          height: widget.radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.blueGrey.withValues(alpha: 0.2),
            border: Border.all(color: Colors.blueAccent, width: 2),
          ),
          child: Stack(
            children: [
              Positioned(
                left: widget.radius + _dragPosition.dx - 20,
                top: widget.radius + _dragPosition.dy - 20,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blueAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
