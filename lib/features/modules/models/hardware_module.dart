import 'package:cloud_firestore/cloud_firestore.dart';

/// Tipos de módulo de hardware. Cada tipo define:
///  - [widgetType]: qué widget del WidgetRegistry lo representa.
///  - [defaultVariables]: variables que publica/consume (rol -> nombre de variable).
///    Los roles son las MISMAS llaves que usan los `bindings` del widget.
///  - [defaultParams]: propiedades del módulo (pines, rangos, fórmula...).
///  - [widgetConfigKeys]: cuáles de esas propiedades pasan al `config` del widget.
enum ModuleKind {
  joystick(
    label: 'Joystick',
    widgetType: 'joystick_2d',
    defaultVariables: {'axis_x': 'JOY_X', 'axis_y': 'JOY_Y'},
    defaultParams: {'pin_x': 'A0', 'pin_y': 'A1', 'pin_button': '', 'return_to_center': true},
    widgetConfigKeys: ['return_to_center'],
  ),
  button(
    label: 'Botón / Interruptor',
    widgetType: 'button_toggle',
    defaultVariables: {'state': 'BTN'},
    defaultParams: {'pin': 'D2', 'is_toggle': false},
    widgetConfigKeys: ['is_toggle'],
  ),
  slider(
    label: 'Slider / Potenciómetro',
    widgetType: 'slider_dial',
    defaultVariables: {'value_output': 'SLIDER'},
    defaultParams: {'pin': 'A0', 'min': 0.0, 'max': 255.0},
    widgetConfigKeys: ['min', 'max'],
  ),
  sensor(
    label: 'Sensor analógico',
    widgetType: 'realtime_chart',
    defaultVariables: {'data_input': 'SENSOR'},
    defaultParams: {
      'pin': 'A0',
      'unit': '',
      'formula': '',
      'buffer_size': 500,
      'visible_points': 200,
    },
    widgetConfigKeys: ['formula', 'buffer_size', 'visible_points'],
  );

  final String label;
  final String widgetType;
  final Map<String, String> defaultVariables;
  final Map<String, dynamic> defaultParams;
  final List<String> widgetConfigKeys;

  const ModuleKind({
    required this.label,
    required this.widgetType,
    required this.defaultVariables,
    required this.defaultParams,
    required this.widgetConfigKeys,
  });

  static ModuleKind fromName(String? name) =>
      ModuleKind.values.firstWhere((k) => k.name == name, orElse: () => ModuleKind.sensor);
}

/// Un módulo físico añadido a un perfil
/// (documento `users/{uid}/profiles/{pid}/modules/{id}`).
///
/// Ejemplo: un joystick con `params {pin_x: A0, pin_y: A1}` y
/// `variables {axis_x: PITCH, axis_y: ROLL}`.
class HardwareModule {
  final String id;
  final String name;
  final ModuleKind kind;

  /// rol del widget -> nombre de variable (ej. `data_input: TEMP_SENS`).
  final Map<String, String> variables;

  /// Propiedades del módulo (pines, rangos, fórmula...).
  final Map<String, dynamic> params;
  final DateTime? createdAt;

  const HardwareModule({
    required this.id,
    required this.name,
    required this.kind,
    required this.variables,
    required this.params,
    this.createdAt,
  });

  /// Módulo nuevo con los valores por defecto de su tipo.
  factory HardwareModule.blank(ModuleKind kind) => HardwareModule(
    id: '',
    name: kind.label,
    kind: kind,
    variables: Map<String, String>.from(kind.defaultVariables),
    params: Map<String, dynamic>.from(kind.defaultParams),
  );

  HardwareModule copyWith({
    String? name,
    ModuleKind? kind,
    Map<String, String>? variables,
    Map<String, dynamic>? params,
  }) =>
      HardwareModule(
        id: id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        variables: variables ?? this.variables,
        params: params ?? this.params,
        createdAt: createdAt,
      );

  /// Subconjunto de [params] que se copia al `config` del widget.
  Map<String, dynamic> toWidgetConfig() => {
    for (final key in kind.widgetConfigKeys)
      if (params.containsKey(key)) key: params[key],
  };

  Map<String, dynamic> toMap() => {
    'name': name,
    'kind': kind.name,
    'variables': variables,
    'params': params,
  };

  factory HardwareModule.fromMap(String id, Map<String, dynamic> map) {
    final kind = ModuleKind.fromName(map['kind'] as String?);
    return HardwareModule(
      id: id,
      name: map['name'] as String? ?? kind.label,
      kind: kind,
      variables: Map<String, String>.from(map['variables'] as Map? ?? kind.defaultVariables),
      params: Map<String, dynamic>.from(map['params'] as Map? ?? kind.defaultParams),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
