import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/core/di/service_locator.dart';
import 'package:nexa/core/widgets/widget_registry.dart';
import 'package:nexa/features/auth/models/user_account.dart';
import 'package:nexa/features/modules/models/hardware_module.dart';
import 'package:nexa/features/profiles/models/profile.dart';

void main() {
  group('Profile', () {
    test('toMap/fromMap round trip', () {
      const p = Profile(
        id: 'p1',
        name: 'Robot',
        board: BoardType.mega,
        transport: TransportKind.mqtt,
        connection: {'host': 'broker.local', 'port': 1883, 'subscribeTopics': ['a', 'b']},
      );
      final back = Profile.fromMap('p1', p.toMap());
      expect(back.name, 'Robot');
      expect(back.board, BoardType.mega);
      expect(back.transport, TransportKind.mqtt);
      expect(back.connection['subscribeTopics'], ['a', 'b']);
    });

    test('valores desconocidos caen en defaults', () {
      final p = Profile.fromMap('x', {'board': 'zzz', 'transport': 'nope'});
      expect(p.board, BoardType.other);
      expect(p.transport, TransportKind.serial);
      expect(p.name, 'Perfil');
    });

    test('transport ids coinciden con los transportId existentes', () {
      expect(TransportKind.serial.id, 'serial');
      expect(TransportKind.mqtt.id, 'mqtt');
    });
  });

  group('HardwareModule', () {
    test('blank usa los defaults del tipo y son copias editables', () {
      final m = HardwareModule.blank(ModuleKind.joystick);
      expect(m.variables, {'axis_x': 'JOY_X', 'axis_y': 'JOY_Y'});
      m.variables['axis_x'] = 'PITCH'; // no debe lanzar (mapa mutable)
      expect(ModuleKind.joystick.defaultVariables['axis_x'], 'JOY_X');
    });

    test('toMap/fromMap round trip', () {
      final m = HardwareModule.blank(ModuleKind.sensor).copyWith(
        name: 'Temp motor',
        variables: {'data_input': 'TEMP_SENS'},
        params: {'pin': 'A2', 'unit': '°C', 'formula': 'val*2', 'buffer_size': 300, 'visible_points': 100},
      );
      final back = HardwareModule.fromMap('m1', m.toMap());
      expect(back.kind, ModuleKind.sensor);
      expect(back.variables['data_input'], 'TEMP_SENS');
      expect(back.params['pin'], 'A2');
    });

    test('toWidgetConfig solo pasa las claves que el widget entiende', () {
      final m = HardwareModule.blank(ModuleKind.sensor);
      final cfg = m.toWidgetConfig();
      expect(cfg.keys, containsAll(['formula', 'buffer_size', 'visible_points']));
      expect(cfg.containsKey('pin'), isFalse);
      expect(cfg.containsKey('unit'), isFalse);
    });

    test('cada tipo de módulo apunta a un widget registrado', () {
      if (!getIt.isRegistered<WidgetRegistry>()) setupServiceLocator();
      final registry = getIt<WidgetRegistry>();
      for (final kind in ModuleKind.values) {
        final w = registry.createFromJson({
          'id': 't',
          'type': kind.widgetType,
          'title': 't',
          'position': {'x': 0, 'y': 0, 'width': 2, 'height': 2},
          'bindings': kind.defaultVariables,
          'config': HardwareModule.blank(kind).toWidgetConfig(),
        });
        expect(w, isNotNull, reason: '${kind.name} -> ${kind.widgetType}');
      }
    });
  });

  group('UserAccount', () {
    test('fromMap y copyWith', () {
      final a = UserAccount.fromMap('u1', {'displayName': 'Fran', 'email': 'f@x.cl'});
      expect(a.copyWith(displayName: 'Paca').displayName, 'Paca');
      expect(a.copyWith(displayName: 'Paca').email, 'f@x.cl');
    });
  });
}


