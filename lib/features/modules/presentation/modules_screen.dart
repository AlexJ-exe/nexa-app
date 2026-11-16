import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../profiles/models/profile.dart';
import '../models/hardware_module.dart';
import '../repositories/module_repository.dart';
import 'module_form_dialog.dart';

/// Módulos (joystick, sensores, botones...) del perfil seleccionado.
class ModulesScreen extends StatelessWidget {
  final Profile profile;
  const ModulesScreen({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final uid = getIt<AuthRepository>().currentUid;
    if (uid == null) return const Scaffold(body: Center(child: Text('Sin sesión')));
    final repo = getIt<ModuleRepository>();

    return Scaffold(
      appBar: AppBar(title: Text('Módulos · ${profile.name}')),
      body: StreamBuilder<List<HardwareModule>>(
        stream: repo.watchModules(uid, profile.id),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final modules = snap.data!;
          if (modules.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Este perfil no tiene módulos.\nAgrega un joystick, sensor, botón...',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: modules.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final m = modules[i];
              final pins = m.params.entries
                  .where((e) => e.key.startsWith('pin') && '${e.value}'.isNotEmpty)
                  .map((e) => '${e.key}: ${e.value}')
                  .join(', ');
              return ListTile(
                leading: const Icon(Icons.memory),
                title: Text(m.name),
                subtitle: Text(
                  '${m.kind.label}${pins.isEmpty ? '' : ' · $pins'}\n'
                      'Variables: ${m.variables.values.join(', ')}',
                ),
                isThreeLine: true,
                onTap: () async {
                  final edited = await ModuleFormDialog.show(context, initial: m);
                  if (edited != null) await repo.updateModule(uid, profile.id, edited);
                },
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Eliminar módulo',
                  onPressed: () => repo.deleteModule(uid, profile.id, m.id),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final module = await ModuleFormDialog.show(context);
          if (module != null) await repo.addModule(uid, profile.id, module);
        },
        icon: const Icon(Icons.add),
        label: const Text('Agregar módulo'),
      ),
    );
  }
}
