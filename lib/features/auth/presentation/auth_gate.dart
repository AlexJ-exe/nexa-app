import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../repositories/auth_repository.dart';
import 'auth_screen.dart';


class AuthGate extends StatelessWidget {
  final WidgetBuilder signedInBuilder;
  const AuthGate({super.key, required this.signedInBuilder});

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthRepository>();
    return StreamBuilder<String?>(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == null) return const AuthScreen();
        return signedInBuilder(context);
      },
    );
  }
}
