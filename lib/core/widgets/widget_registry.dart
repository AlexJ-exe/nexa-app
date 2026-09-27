import 'widget_contract.dart';

typedef WidgetBuilderFunction = DashboardWidgetContract Function({
  required String id,
  required String title,
  required WidgetPosition position,
  required Map<String, String> bindings,
  required Map<String, dynamic> config,
});

/// Registry and Factory for dynamic widget instantiation
class WidgetRegistry {
  final Map<String, WidgetBuilderFunction> _registry = {};

  /// Register a widget type with its factory builder
  void registerWidget(String type, WidgetBuilderFunction builder) {
    _registry[type] = builder;
  }

  /// Create a widget instance from JSON configuration
  DashboardWidgetContract? createFromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    if (type == null || !_registry.containsKey(type)) return null;

    final builder = _registry[type]!;
    return builder(
      id: json['id'] as String? ?? 'widget_${DateTime.now().millisecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Widget',
      position: WidgetPosition.fromJson(json['position'] as Map<String, dynamic>? ?? {}),
      bindings: Map<String, String>.from(json['bindings'] as Map? ?? {}),
      config: Map<String, dynamic>.from(json['config'] as Map? ?? {}),
    );
  }

  /// List all registered widget type identifiers
  List<String> getRegisteredTypes() => _registry.keys.toList();
}
