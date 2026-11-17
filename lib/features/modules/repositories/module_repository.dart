import '../models/hardware_module.dart';

/// Contrato de persistencia de los módulos de un perfil.
abstract class ModuleRepository {
  Stream<List<HardwareModule>> watchModules(String uid, String profileId);

  /// Lectura única (la usa el dashboard al añadir un widget).
  Future<List<HardwareModule>> getModules(String uid, String profileId);

  Future<String> addModule(String uid, String profileId, HardwareModule module);
  Future<void> updateModule(String uid, String profileId, HardwareModule module);
  Future<void> deleteModule(String uid, String profileId, String moduleId);
}
