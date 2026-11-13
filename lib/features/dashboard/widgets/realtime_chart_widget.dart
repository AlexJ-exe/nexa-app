import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/utils/expression_evaluator.dart';
import '../../../core/widgets/widget_contract.dart';

class RealtimeChartWidget implements DashboardWidgetContract {
  @override
  final String id;
  @override
  final String type = 'realtime_chart';
  @override
  final String title;
  @override
  final WidgetPosition position;
  @override
  final Map<String, String> bindings;
  @override
  final Map<String, dynamic> config;

  final List<FlSpot> _spots = [];
  int _counter = 0;

  RealtimeChartWidget({
    required this.id,
    required this.title,
    required this.position,
    required this.bindings,
    required this.config,
  });

  @override
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables) {
    final String bindingKey = bindings['data_input'] ?? 'sensor_val';
    final String formula = config['formula'] as String? ?? '';
    final int bufferSize = (config['buffer_size'] as int?) ?? 500;
    final int visiblePoints = (config['visible_points'] as int?) ?? 200;

    final rawVal = (currentVariables[bindingKey] as num?)?.toDouble();

    if (rawVal != null) {
      final processedVal = ExpressionEvaluator.evaluate(formula, rawVal) ?? rawVal;
      _counter++;
      _spots.add(FlSpot(_counter.toDouble(), processedVal));

      if (_spots.length > bufferSize) {
        _spots.removeAt(0);
      }
    }

    final displaySpots = _spots.length > visiblePoints
        ? _spots.sublist(_spots.length - visiblePoints)
        : _spots;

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
              child: displaySpots.isEmpty
                  ? const Center(child: Text('Esperando datos...', style: TextStyle(color: Colors.grey)))
                  : LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: true),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: true),
                        lineBarsData: [
                          LineChartBarData(
                            spots: displaySpots,
                            isCurved: true,
                            color: Colors.blueAccent,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                          ),
                        ],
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
