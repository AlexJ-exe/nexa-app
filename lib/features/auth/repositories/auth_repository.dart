import '../models/user_account.dart';


class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}


abstract class AuthRepository {
  Stream<String?> get authStateChanges;

  String? get currentUid;

  Future<void> signIn({required String email, required String password});

  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  Stream<UserAccount?> watchAccount(String uid);

  Future<void> updateDisplayName(String uid, String displayName);
}