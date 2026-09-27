import 'package:get_it/get_it.dart';
import '../transport/event_bus.dart';

final GetIt getIt = GetIt.instance;

/// Initialize Service Locator dependencies
void setupServiceLocator() {
  // Register Central Event Bus as Singleton
  getIt.registerLazySingleton<TransportEventBus>(() => TransportEventBus());
}
