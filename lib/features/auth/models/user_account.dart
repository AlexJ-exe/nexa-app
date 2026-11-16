import 'package:cloud_firestore/cloud_firestore.dart';

/// Cuenta de un usuario de Nexa (documento `users/{uid}`).
class UserAccount {
  final String uid;
  final String displayName;
  final String email;
  final DateTime? createdAt;

  const UserAccount({
    required this.uid,
    required this.displayName,
    required this.email,
    this.createdAt,
  });

  UserAccount copyWith({String? displayName}) => UserAccount(
        uid: uid,
        displayName: displayName ?? this.displayName,
        email: email,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'email': email,
      };

  factory UserAccount.fromMap(String uid, Map<String, dynamic> map) {
    return UserAccount(
      uid: uid,
      displayName: map['displayName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
