import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../models/user_account.dart';
import '../repositories/auth_repository.dart';
import 'sign_out.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _editName(BuildContext context, UserAccount account) async {
    final ctrl = TextEditingController(text: account.displayName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar nombre'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newName != null && newName.isNotEmpty) {
      await getIt<AuthRepository>().updateDisplayName(account.uid, newName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthRepository>();
    final uid = auth.currentUid;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: uid == null
          ? const Center(child: Text('Sin sesión'))
          : StreamBuilder<UserAccount?>(
        stream: auth.watchAccount(uid),
        builder: (context, snap) {
          final account = snap.data;
          if (account == null) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  child: Text(
                    account.displayName.isEmpty ? '?' : account.displayName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(account.displayName),
                subtitle: const Text('Nombre'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _editName(context, account),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.email),
                title: Text(account.email),
                subtitle: const Text('Correo'),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
                onPressed: () => signOutAndReset(context),
              ),
            ],
          );
        },
      ),
    );
  }
}
