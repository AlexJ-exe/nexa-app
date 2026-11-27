import 'package:get_it/get_it.dart';
import '../../features/dashboard/widgets/button_toggle_widget.dart';
import '../../features/dashboard/widgets/joystick_widget.dart';
import '../../features/dashboard/widgets/realtime_chart_widget.dart';
import '../../features/dashboard/widgets/slider_widget.dart';
import '../../features/dashboard/widgets/analog_indicator_widget.dart';
import '../../features/dashboard/widgets/serial_terminal_widget.dart';
import '../transport/hardware_transport.dart';
import '../../data/transports/mqtt_transport.dart';
import '../../data/transports/serial_transport.dart';
import '../../data/transports/ble_transport.dart';
import '../transport/event_bus.dart';
import '../widgets/widget_registry.dart';

final GetIt getIt = GetIt.instance;

void setupServiceLocator() {
  // Register Central Event Bus as Singleton
  getIt.registerLazySingleton<TransportEventBus>(() => TransportEventBus());
  
  // Register Transports
  getIt.registerLazySingleton<HardwareTransport>(() => MqttTransport(), instanceName: 'mqtt');
  getIt.registerLazySingleton<HardwareTransport>(() => SerialTransport(), instanceName: 'serial');
  getIt.registerLazySingleton<HardwareTransport>(() => BleTransport(), instanceName: 'ble');

  // Register WidgetRegistry as Singleton with default core widgets
  getIt.registerLazySingleton<WidgetRegistry>(() {
    final registry = WidgetRegistry();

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
      'button_toggle',
      ({required id, required title, required position, required bindings, required config}) => ButtonToggleWidget(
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

    registry.registerWidget(
      'realtime_chart',
      ({required id, required title, required position, required bindings, required config}) => RealtimeChartWidget(
        id: id,
        title: title,
        position: position,
        bindings: bindings,
        config: config,
      ),
    );
    registry.registerWidget(
      'rpm_gauge',
          ({required id, required title, required position, required bindings, required config}) => RpmGaugeWidget(
        id: id,
        title: title,
        position: position,
        bindings: bindings,
        config: config,
      ),
    );

    registry.registerWidget(
      'serial_terminal',
          ({required id, required title, required position, required bindings, required config}) => SerialTerminalWidget(
        id: id,
        title: title,
        position: position,
        bindings: bindings,
        config: config,
      ),
    );


    return registry;
  });
}
