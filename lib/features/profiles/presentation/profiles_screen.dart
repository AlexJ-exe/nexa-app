import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../auth/presentation/account_screen.dart';
import '../../auth/repositories/auth_repository.dart';
import '../models/profile.dart';
import '../repositories/profile_repository.dart';
import 'profile_form_dialog.dart';

/// Pantalla que aparece justo después del login: elegir o crear un perfil.
class ProfilesScreen extends StatelessWidget {
  /// Cómo se abre el dashboard de un perfil. Se inyecta desde `main.dart`
  /// para que esta pantalla no dependa del dashboard (ni de `main.dart`).
  final Widget Function(BuildContext context, Profile profile) dashboardBuilder;

  const ProfilesScreen({super.key, required this.dashboardBuilder});

  Future<void> _confirmDelete(BuildContext context, String uid, Profile p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar "${p.name}"?'),
        content: const Text('Se borrarán también sus módulos y su dashboard.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok == true) await getIt<ProfileRepository>().deleteProfile(uid, p.id);
  }

  @override
  Widget build(BuildContext context) {
    final uid = getIt<AuthRepository>().currentUid;
    if (uid == null) return const Scaffold(body: Center(child: Text('Sin sesión')));
    final repo = getIt<ProfileRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis perfiles'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            tooltip: 'Mi cuenta',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AccountScreen())),
          ),
        ],
      ),
      body: StreamBuilder<List<Profile>>(
        stream: repo.watchProfiles(uid),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final profiles = snap.data!;
          if (profiles.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aún no tienes perfiles.\nCrea uno para empezar a armar tu dashboard.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: profiles.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = profiles[i];
              return ListTile(
                leading: const Icon(Icons.developer_board),
                title: Text(p.name),
                subtitle: Text('${p.board.label} · ${p.transport.label}'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (ctx) => dashboardBuilder(ctx, p)),
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'edit') {
                      final edited = await ProfileFormDialog.show(context, initial: p);
                      if (edited != null) await repo.updateProfile(uid, edited);
                    } else if (action == 'delete') {
                      await _confirmDelete(context, uid, p);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            builder: (ctx) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Nuevo perfil en blanco'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final profile = await ProfileFormDialog.show(context);
                    if (profile != null) await repo.addProfile(uid, profile);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.smart_toy),
                  title: const Text('Configurar ArcBotics Sparki'),
                  subtitle: const Text('Autoconfigura conexión Bluetooth para Sparki'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final profile = await ProfileFormDialog.show(
                      context,
                      initial: const Profile(
                        id: '',
                        name: 'Mi Sparki',
                        board: BoardType.sparki,
                        transport: TransportKind.ble,
                        connection: {'deviceName': 'Sparki'},
                      ),
                    );
                    if (profile != null) await repo.addProfile(uid, profile);
                  },
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Nuevo perfil'),
      ),
    );
  }
}
