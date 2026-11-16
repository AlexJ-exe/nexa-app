import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/firebase/firestore_paths.dart';
import '../models/profile.dart';
import 'profile_repository.dart';

class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _db;

  FirestoreProfileRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _profiles(String uid) =>
      _db.collection(FirestorePaths.profilesOf(uid));

  @override
  Stream<List<Profile>> watchProfiles(String uid) {
    return _profiles(uid).snapshots().map((snap) {
      final list = snap.docs.map((d) => Profile.fromMap(d.id, d.data())).toList();
      // Orden en el cliente: un perfil recién creado sin conexión aún no
      // tiene createdAt (serverTimestamp) y un orderBy lo dejaría fuera.
      list.sort((a, b) {
        final da = a.createdAt, db = b.createdAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
      return list;
    });
  }

  @override
  Future<String> addProfile(String uid, Profile profile) async {
    final ref = await _profiles(uid).add({
      ...profile.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  @override
  Future<void> updateProfile(String uid, Profile profile) {
    return _profiles(uid).doc(profile.id).update(profile.toMap());
  }

  @override
  Future<void> deleteProfile(String uid, String profileId) async {
    // Firestore NO borra subcolecciones en cascada: se vacían a mano.
    for (final sub in [
      FirestorePaths.modulesOf(uid, profileId),
      FirestorePaths.pagesOf(uid, profileId),
      FirestorePaths.widgetsOf(uid, profileId),
    ]) {
      final docs = await _db.collection(sub).get();
      // Un batch admite máx. 500 operaciones: se parte en trozos de 400.
      for (var i = 0; i < docs.docs.length; i += 400) {
        final batch = _db.batch();
        for (final d in docs.docs.skip(i).take(400)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await _profiles(uid).doc(profileId).delete();
  }
}
