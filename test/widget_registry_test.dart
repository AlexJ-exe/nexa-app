import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/core/widgets/widget_contract.dart';
import 'package:nexa/core/widgets/widget_registry.dart';
import 'package:nexa/features/dashboard/widgets/joystick_widget.dart';
import 'package:nexa/features/dashboard/widgets/slider_widget.dart';

void main() {
  group('Widget Registry Tests', () {
    late WidgetRegistry registry;

    setUp(() {
      registry = WidgetRegistry();
      registry.registerWidget(
        'joystick_2d',
        ({required id, required title, required position, required bindings, required config}) => JoystickWidget(
          id: id,
          title: title,
          position: position,
          bindings: bindings,
          config: config,
        ),
      );
      registry.registerWidget(
        'slider_dial',
        ({required id, required title, required position, required bindings, required config}) => SliderWidget(
          id: id,
          title: title,
          position: position,
          bindings: bindings,
          config: config,
        ),
      );
    });

    test('Register and list widget types', () {
      final types = registry.getRegisteredTypes();
      expect(types, contains('joystick_2d'));
      expect(types, contains('slider_dial'));
    });

    test('Instantiate widget from JSON definition', () {
      final jsonDef = {
        'id': 'joy_main',
        'type': 'joystick_2d',
        'title': 'Mando Principal',
        'position': {'x': 0, 'y': 0, 'width': 4, 'height': 4},
        'bindings': {'axis_x': 'PITCH', 'axis_y': 'ROLL'},
        'config': {'return_to_center': true},
      };

      final widget = registry.createFromJson(jsonDef);
      expect(widget, isNotNull);
      expect(widget!.id, equals('joy_main'));
      expect(widget.type, equals('joystick_2d'));
      expect(widget.position.width, equals(4));
    });

    test('Return null for unregistered widget type', () {
      final jsonDef = {
        'id': 'unknown_widget',
        'type': 'unknown_type',
        'title': 'Unknown',
      };

      final widget = registry.createFromJson(jsonDef);
      expect(widget, isNull);
    });
  });
}
