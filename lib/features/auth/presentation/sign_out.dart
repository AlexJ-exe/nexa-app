import 'package:flutter/material.dart';
import '../../../core/di/service_locator.dart';
import '../repositories/auth_repository.dart';


Future<void> signOutAndReset(BuildContext context) async {
  Navigator.of(context).popUntil((route) => route.isFirst);
  await getIt<AuthRepository>().signOut();
}
