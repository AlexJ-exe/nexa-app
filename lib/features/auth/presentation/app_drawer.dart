import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../../modules/presentation/modules_screen.dart';
import '../../profiles/models/profile.dart';
import '../models/user_account.dart';
import '../repositories/auth_repository.dart';
import 'account_screen.dart';
import 'sign_out.dart';

class AppDrawer extends StatelessWidget {
  final Profile profile;
  const AppDrawer({super.key, required this.profile});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).pop(); // cierra el drawer
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthRepository>();
    final uid = auth.currentUid;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          StreamBuilder<UserAccount?>(
            stream: uid == null ? const Stream.empty() : auth.watchAccount(uid),
            builder: (context, snap) {
              final a = snap.data;
              return UserAccountsDrawerHeader(
                accountName: Text('${a?.displayName ?? ''}  ·  ${profile.name}'),
                accountEmail: Text(a?.email ?? ''),
                currentAccountPicture: CircleAvatar(
                  child: Text(
                    (a?.displayName.isNotEmpty ?? false) ? a!.displayName[0].toUpperCase() : '?',
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.dashboard),
            title: const Text('Dashboard'),
            onTap: () => Navigator.of(context).pop(),
          ),
          ListTile(
            leading: const Icon(Icons.memory),
            title: const Text('Módulos del perfil'),
            onTap: () => _open(context, ModulesScreen(profile: profile)),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz),
            title: const Text('Cambiar de perfil'),
            onTap: () {
              Navigator.of(context).pop(); // drawer
              Navigator.of(context).pop(); // dashboard -> lista de perfiles
            },
          ),
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: const Text('Mi cuenta'),
            onTap: () => _open(context, const AccountScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () => signOutAndReset(context),
          ),
        ],
      ),
    );
  }
}
