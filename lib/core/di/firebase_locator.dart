import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/repositories/firebase_auth_repository.dart';
import '../../features/canvas/repositories/dashboard_repository.dart';
import '../../features/canvas/repositories/firestore_dashboard_repository.dart';
import '../../features/modules/repositories/firestore_module_repository.dart';
import '../../features/modules/repositories/module_repository.dart';
import '../../features/profiles/repositories/firestore_profile_repository.dart';
import '../../features/profiles/repositories/profile_repository.dart';
import '../widgets/widget_registry.dart';
import 'service_locator.dart';


void setupFirebaseServices() {
  getIt.registerLazySingleton<AuthRepository>(() => FirebaseAuthRepository());
  getIt.registerLazySingleton<ProfileRepository>(() => FirestoreProfileRepository());
  getIt.registerLazySingleton<ModuleRepository>(() => FirestoreModuleRepository());
  getIt.registerLazySingleton<DashboardRepository>(
        () => FirestoreDashboardRepository(registry: getIt<WidgetRegistry>()),
  );
}
