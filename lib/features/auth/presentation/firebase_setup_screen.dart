import 'package:flutter/material.dart';


class FirebaseSetupScreen extends StatelessWidget {
  final String? error;
  const FirebaseSetupScreen({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 16),
              Text('Firebase sin configurar',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              const Text(
                'Ejecuta `flutterfire configure` en la raíz del proyecto y vuelve a '
                    'compilar. Pasos completos en docs/FIREBASE_SETUP.md.',
              ),
              if (error != null) ...[
                const SizedBox(height: 16),
                Text(error!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
