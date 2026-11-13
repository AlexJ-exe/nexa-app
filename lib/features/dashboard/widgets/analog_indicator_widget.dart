import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/widgets/widget_contract.dart';

class RpmGaugeWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'rpm_gauge';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  RpmGaugeWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final double maxRpm = (config['max_rpm'] as num?)?.toDouble() ?? 8000.0;
    final double redlineRpm = (config['redline_rpm'] as num?)?.toDouble() ?? 6500.0;
    final String bindingKey = bindings['value'] ?? 'rpm_val';
    final double currentRpm = (currentVariables[bindingKey] as num?)?.toDouble() ?? 0.0;

    return SizedBox.expand(
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 4), // Reduced to avoid overflow
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: _RpmPainter(
                      rpm: currentRpm.clamp(0.0, maxRpm),
                      maxRpm: maxRpm,
                      redlineRpm: redlineRpm,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${currentRpm.round()} RPM',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: currentRpm >= redlineRpm ? Colors.redAccent : null,
                  ),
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

class _RpmPainter extends CustomPainter {
  final double rpm;
  final double maxRpm;
  final double redlineRpm;
  final Color color;

  _RpmPainter({
    required this.rpm,
    required this.maxRpm,
    required this.redlineRpm,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    const startAngle = 135 * (math.pi / 180);
    const sweepAngle = 270 * (math.pi / 180);

    final rect = Rect.fromCircle(center: center, radius: radius * 0.85);
    final activeColor = rpm >= redlineRpm ? Colors.redAccent : color;
    final ratio = rpm / maxRpm;


    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = Colors.grey.withAlpha(60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.12
        ..strokeCap = StrokeCap.round,
    );


    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle * ratio,
      false,
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.12
        ..strokeCap = StrokeCap.round,
    );

    final angle = startAngle + (sweepAngle * ratio);
    canvas.drawLine(
      center,
      Offset(center.dx + radius * 0.7 * math.cos(angle), center.dy + radius * 0.7 * math.sin(angle)),
      Paint()
        ..color = activeColor
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(center, radius * 0.1, Paint()..color = activeColor);
  }

  @override
  bool shouldRepaint(covariant _RpmPainter old) => old.rpm != rpm;
}