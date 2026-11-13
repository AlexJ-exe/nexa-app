import 'package:flutter/material.dart';
import 'core/constants.dart';
import 'core/di/service_locator.dart';
import 'core/widgets/widget_contract.dart';
import 'features/canvas/models/dashboard_page.dart';
import 'features/canvas/presentation/custom_canvas.dart';
import 'features/canvas/presentation/widget_picker_dialog.dart';
import 'features/canvas/presentation/widget_config_dialog.dart';
import 'features/dashboard/widgets/joystick_widget.dart';
import 'features/dashboard/widgets/realtime_chart_widget.dart';
import 'features/dashboard/widgets/slider_widget.dart';
import 'features/dashboard/widgets/analog_indicator_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupServiceLocator();
  runApp(const NexaDashboardApp());
}

class NexaDashboardApp extends StatelessWidget {
  const NexaDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      home: const DashboardHomeScreen(),
    );
  }
}

class DashboardHomeScreen extends StatefulWidget {
  const DashboardHomeScreen({super.key});

  @override
  State<DashboardHomeScreen> createState() => _DashboardHomeScreenState();
}

class _DashboardHomeScreenState extends State<DashboardHomeScreen> with TickerProviderStateMixin {
  bool isDesignMode = false;
  final Map<String, dynamic> _variables = {
    'TEMP_SENS': 24.5,
    'slider_val': 120.0,
  };

  late List<DashboardPage> _pages;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(
        id: 'page_main',
        title: 'Mando & Control',
        widgets: [
          JoystickWidget(
            id: 'joy_main',
            title: 'Mando Principal',
            position: WidgetPosition(x: 0, y: 0, width: 4, height: 4),
            bindings: {'axis_x': 'PITCH', 'axis_y': 'ROLL'},
            config: {'return_to_center': true},
          ),
          SliderWidget(
            id: 'slider_speed',
            title: 'Velocidad Motor PWM',
            position: WidgetPosition(x: 4, y: 0, width: 4, height: 3),
            bindings: {'value_output': 'slider_val'},
            config: {'min': 0.0, 'max': 255.0},
            onChanged: (val) {
              setState(() {
                _variables['slider_val'] = val;
              });
            },
          ),
        ],
      ),
      DashboardPage(
        id: 'page_sensors',
        title: 'Telemetría',
        widgets: [
          RealtimeChartWidget(
            id: 'chart_temp',
            title: 'Temperatura Motor (°C)',
            position: WidgetPosition(x: 0, y: 0, width: 8, height: 4),
            bindings: {'data_input': 'TEMP_SENS'},
            config: {
              'formula': '(val * 5.0) / 1023.0 * 100.0',
              'buffer_size': 500,
              'visible_points': 200,
            },
          ),
        ],
      ),
    ];

    _tabController = TabController(length: _pages.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _addNewPage() {
    final newPageId = 'page_${DateTime.now().millisecondsSinceEpoch}';
    final newPage = DashboardPage(
      id: newPageId,
      title: 'Vista ${_pages.length + 1}',
      widgets: [],
    );

    setState(() {
      _pages.add(newPage);
      _tabController.dispose();
      _tabController = TabController(length: _pages.length, vsync: this, initialIndex: _pages.length - 1);
    });
  }

  void _addNewWidgetToCurrentPage() async {
    final selectedWidget = await WidgetPickerDialog.show(context);
    if (selectedWidget != null) {
      setState(() {
        final currentPage = _pages[_tabController.index];
        currentPage.widgets.add(selectedWidget);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        centerTitle: true,
        actions: [
          Row(
            children: [
              Text(
                isDesignMode ? 'Modo Edición' : 'Modo Operación',
                style: TextStyle(
                  color: isDesignMode ? Colors.amberAccent : Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Switch(
                value: isDesignMode,
                activeThumbColor: Colors.amberAccent,
                onChanged: (val) {
                  setState(() {
                    isDesignMode = val;
                  });
                },
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabs: [
                    for (final page in _pages) Tab(text: page.title),
                  ],
                ),
              ),
              if (isDesignMode)
                IconButton(
                  icon: const Icon(Icons.add_to_photos, color: Colors.amberAccent),
                  tooltip: 'Agregar Pestaña',
                  onPressed: _addNewPage,
                ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          for (final page in _pages)
            CustomCanvas(
              widgets: page.widgets,
              currentVariables: _variables,
              isDesignMode: isDesignMode,
              onWidgetPositionChanged: (widgetId, newPosition) {
                setState(() {
                  final index = page.widgets.indexWhere((w) => w.id == widgetId);
                  if (index != -1) {
                    final oldWidget = page.widgets[index];
                    if (oldWidget is JoystickWidget) {
                      page.widgets[index] = JoystickWidget(
                        id: oldWidget.id,
                        title: oldWidget.title,
                        position: newPosition,
                        bindings: oldWidget.bindings,
                        config: oldWidget.config,
                        onChanged: oldWidget.onChanged,
                      );
                    } else if (oldWidget is SliderWidget) {
                      page.widgets[index] = SliderWidget(
                        id: oldWidget.id,
                        title: oldWidget.title,
                        position: newPosition,
                        bindings: oldWidget.bindings,
                        config: oldWidget.config,
                        onChanged: oldWidget.onChanged,
                      );
                    } else if (oldWidget is RealtimeChartWidget) {
                      page.widgets[index] = RealtimeChartWidget(
                        id: oldWidget.id,
                        title: oldWidget.title,
                        position: newPosition,
                        bindings: oldWidget.bindings,
                        config: oldWidget.config,
                      );
                    }
                  }
                });
              },
              onWidgetConfigureTap: (widgetData) async {
                final newConfig = await WidgetConfigDialog.show(context, widgetData);
                if (newConfig != null) {
                  setState(() {
                    final index = page.widgets.indexWhere((w) => w.id == widgetData.id);
                    if (index != -1) {
                      final oldWidget = page.widgets[index];
                      // Re-instantiate with new config using the registry logic
                      if (oldWidget is JoystickWidget) {
                        page.widgets[index] = JoystickWidget(
                          id: oldWidget.id,
                          position: oldWidget.position,
                          title: newConfig['title'],
                          bindings: Map<String, String>.from(newConfig['bindings']),
                          config: Map<String, dynamic>.from(newConfig['config']),
                          onChanged: oldWidget.onChanged,
                        );
                      } else if (oldWidget is SliderWidget) {
                        page.widgets[index] = SliderWidget(
                          id: oldWidget.id,
                          position: oldWidget.position,
                          title: newConfig['title'],
                          bindings: Map<String, String>.from(newConfig['bindings']),
                          config: Map<String, dynamic>.from(newConfig['config']),
                          onChanged: oldWidget.onChanged,
                        );
                      } else if (oldWidget is RealtimeChartWidget) {
                        page.widgets[index] = RealtimeChartWidget(
                          id: oldWidget.id,
                          position: oldWidget.position,
                          title: newConfig['title'],
                          bindings: Map<String, String>.from(newConfig['bindings']),
                          config: Map<String, dynamic>.from(newConfig['config']),
                        );
                      } else if (oldWidget is RpmGaugeWidget) {
                        page.widgets[index] = RpmGaugeWidget(
                          id: oldWidget.id,
                          position: oldWidget.position,
                          title: newConfig['title'],
                          bindings: Map<String, String>.from(newConfig['bindings']),
                          config: Map<String, dynamic>.from(newConfig['config']),
                        );
                      }
                    }
                  });
                }
              },
              onWidgetDeleteTap: (widgetId) {
                setState(() {
                  page.widgets.removeWhere((w) => w.id == widgetId);
                });
              },
            ),
        ],
      ),
      floatingActionButton: isDesignMode
          ? FloatingActionButton.extended(
              onPressed: _addNewWidgetToCurrentPage,
              icon: const Icon(Icons.add),
              label: const Text('Agregar Módulo'),
              backgroundColor: Colors.amberAccent,
              foregroundColor: Colors.black,
            )
          : null,
    );
  }
}
