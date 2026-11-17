import '../../../core/widgets/widget_contract.dart';
import '../models/dashboard_page.dart';

/// Contrato de persistencia del dashboard de un perfil: pestañas y widgets.
abstract class DashboardRepository {
  /// Carga las pestañas (en orden) con sus widgets ya instanciados.
  Future<List<DashboardPage>> loadPages(String uid, String profileId);

  Future<void> savePage(String uid, String profileId, DashboardPage page, int order);

  /// Guarda (crea o reemplaza) un widget: título, posición, bindings y config.
  Future<void> saveWidget(
      String uid,
      String profileId,
      String pageId,
      DashboardWidgetContract widget,
      );

  Future<void> deleteWidget(String uid, String profileId, String widgetId);
}
