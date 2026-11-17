import '../../../core/widgets/widget_contract.dart';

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
