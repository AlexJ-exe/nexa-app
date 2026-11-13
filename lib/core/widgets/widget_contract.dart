import 'package:flutter/material.dart';

/// Configuration data for widget positioning within the canvas grid
class WidgetPosition {
  final int x;
  final int y;
  final int width;
  final int height;

  WidgetPosition({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };

  factory WidgetPosition.fromJson(Map<String, dynamic> json) {
    return WidgetPosition(
      x: json['x'] as int? ?? 0,
      y: json['y'] as int? ?? 0,
      width: json['width'] as int? ?? 2,
      height: json['height'] as int? ?? 2,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WidgetPosition &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => x.hashCode ^ y.hashCode ^ width.hashCode ^ height.hashCode;
}

/// Abstract Contract for all Dashboard Widgets
abstract class DashboardWidgetContract {
  String get id;
  String get type;
  String get title;
  WidgetPosition get position;
  Map<String, String> get bindings;
  Map<String, dynamic> get config;

  /// Render the interactive Flutter UI component
  Widget buildWidget(BuildContext context, Map<String, dynamic> currentVariables);

  /// Convert widget metadata and config to JSON for profile persistence
  Map<String, dynamic> toJson();
}
