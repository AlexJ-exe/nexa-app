import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/firebase/firestore_paths.dart';
import '../../../core/widgets/widget_contract.dart';
import '../../../core/widgets/widget_registry.dart';
import '../models/dashboard_page.dart';
import 'dashboard_repository.dart';

class FirestoreDashboardRepository implements DashboardRepository {
  final FirebaseFirestore _db;
  final WidgetRegistry _registry;

  FirestoreDashboardRepository({required WidgetRegistry registry, FirebaseFirestore? firestore})
      : _registry = registry,
        _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _pages(String uid, String pid) =>
      _db.collection(FirestorePaths.pagesOf(uid, pid));

  CollectionReference<Map<String, dynamic>> _widgets(String uid, String pid) =>
      _db.collection(FirestorePaths.widgetsOf(uid, pid));

  @override
  Future<List<DashboardPage>> loadPages(String uid, String profileId) async {
    final pageDocs = await _pages(uid, profileId).get();
    final widgetDocs = await _widgets(uid, profileId).get();

    final sortedPages = pageDocs.docs.toList()
      ..sort((a, b) => ((a.data()['order'] as num?) ?? 0).compareTo((b.data()['order'] as num?) ?? 0));

    return [
      for (final p in sortedPages)
        DashboardPage(
          id: p.id,
          title: p.data()['title'] as String? ?? 'Vista',
          // El documento tiene el mismo formato que `toJson()`, así que el
          // WidgetRegistry lo reconstruye directamente. Si el tipo ya no
          // existe createFromJson devuelve null y whereType lo descarta.
          widgets: widgetDocs.docs
              .where((w) => w.data()['pageId'] == p.id)
              .map((w) => _registry.createFromJson({...w.data(), 'id': w.id}))
              .whereType<DashboardWidgetContract>()
              .toList(),
        ),
    ];
  }

  @override
  Future<void> savePage(String uid, String profileId, DashboardPage page, int order) {
    return _pages(uid, profileId).doc(page.id).set({'title': page.title, 'order': order});
  }

  @override
  Future<void> saveWidget(
      String uid,
      String profileId,
      String pageId,
      DashboardWidgetContract widget,
      ) {
    return _widgets(uid, profileId).doc(widget.id).set({
      ...widget.toJson(), // id, type, title, position, bindings, config
      'pageId': pageId,
    });
  }

  @override
  Future<void> deleteWidget(String uid, String profileId, String widgetId) {
    return _widgets(uid, profileId).doc(widgetId).delete();
  }
}
