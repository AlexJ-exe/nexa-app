import '../../../core/widgets/widget_contract.dart';

/// Representation of a single dashboard tab view/page
class DashboardPage {
  final String id;
  String title;
  final List<DashboardWidgetContract> widgets;

  DashboardPage({
    required this.id,
    required this.title,
    required this.widgets,
  });
}
