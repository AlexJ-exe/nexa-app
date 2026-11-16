import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/firebase/firestore_paths.dart';
import '../models/hardware_module.dart';
import 'module_repository.dart';

class FirestoreModuleRepository implements ModuleRepository {
  final FirebaseFirestore _db;

  FirestoreModuleRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid, String profileId) =>
      _db.collection(FirestorePaths.modulesOf(uid, profileId));

  List<HardwareModule> _toSortedList(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map((d) => HardwareModule.fromMap(d.id, d.data())).toList();
    list.sort((a, b) {
      final da = a.createdAt, db = b.createdAt;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    return list;
  }

  @override
  Stream<List<HardwareModule>> watchModules(String uid, String profileId) =>
      _col(uid, profileId).snapshots().map(_toSortedList);

  @override
  Future<List<HardwareModule>> getModules(String uid, String profileId) async =>
      _toSortedList(await _col(uid, profileId).get());

  @override
  Future<String> addModule(String uid, String profileId, HardwareModule module) async {
    final ref = await _col(uid, profileId).add({
      ...module.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  @override
  Future<void> updateModule(String uid, String profileId, HardwareModule module) =>
      _col(uid, profileId).doc(module.id).update(module.toMap());

  @override
  Future<void> deleteModule(String uid, String profileId, String moduleId) =>
      _col(uid, profileId).doc(moduleId).delete();
}
