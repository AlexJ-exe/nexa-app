import 'dart:async';
import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'core/di/firebase_locator.dart';
import 'core/di/service_locator.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/transport/event_bus.dart';
import 'core/transport/hardware_transport.dart';
import 'core/widgets/widget_contract.dart';
import 'core/widgets/widget_registry.dart';
import 'data/parsers/json_parser.dart';
import 'data/parsers/kv_parser.dart';
import 'features/auth/presentation/app_drawer.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/presentation/firebase_setup_screen.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/canvas/models/dashboard_page.dart';
import 'features/canvas/presentation/custom_canvas.dart';
import 'features/canvas/presentation/module_link_dialog.dart';
import 'features/canvas/presentation/widget_config_dialog.dart';
import 'features/canvas/presentation/widget_picker_dialog.dart';
import 'features/canvas/repositories/dashboard_repository.dart';
import 'features/dashboard/presentation/connection_settings_dialog.dart';
import 'features/dashboard/widgets/analog_indicator_widget.dart';
import 'features/dashboard/widgets/button_toggle_widget.dart';
import 'features/dashboard/widgets/joystick_widget.dart';
import 'features/dashboard/widgets/realtime_chart_widget.dart';
import 'features/dashboard/widgets/slider_widget.dart';
import 'features/modules/models/hardware_module.dart';
import 'features/modules/repositories/module_repository.dart';
import 'features/profiles/models/profile.dart';
import 'features/profiles/presentation/profiles_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupServiceLocator();

  final firebase = await initializeFirebase();
  if (firebase.ok) setupFirebaseServices();

  runApp(NexaDashboardApp(firebase: firebase));
}

class NexaDashboardApp extends StatelessWidget {
  final FirebaseInitResult firebase;
  const NexaDashboardApp({super.key, required this.firebase});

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
      home: firebase.ok
          ? AuthGate(
              signedInBuilder: (_) => ProfilesScreen(
                dashboardBuilder: (_, profile) => DashboardHomeScreen(profile: profile),
              ),
            )
          : FirebaseSetupScreen(error: firebase.error),
    );
  }
}

class _PendingSave {
  final String pageId;
  final DashboardWidgetContract widget;
  final Timer timer;
  _PendingSave(this.pageId, this.widget, this.timer);
}

class DashboardHomeScreen extends StatefulWidget {
  final Profile profile;
  const DashboardHomeScreen({super.key, required this.profile});

  @override
  State<DashboardHomeScreen> createState() => _DashboardHomeScreenState();
}

class _DashboardHomeScreenState extends State<DashboardHomeScreen> with TickerProviderStateMixin {
  bool isDesignMode = false;
  final Map<String, dynamic> _variables = {
    'TEMP_SENS': 24.5,
    'slider_val': 120.0,
    'temp': 24.5,
    'rpm_val': 1000.0,
    'relay_1': false,
    'servo': 90.0,
  };

  List<DashboardPage> _pages = [];
  TabController? _tabController;
  bool _loading = true;
  String? _loadError;

  final Map<String, _PendingSave> _pendingSaves = {};

  String get _uid => getIt<AuthRepository>().currentUid!;
  String get _profileId => widget.profile.id;
  DashboardRepository get _repo => getIt<DashboardRepository>();

  StreamSubscription? _transportSub;
  StreamSubscription? _eventBusSub;

  void _setupTransportListener() {
    try {
      final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
      _transportSub = mqtt.dataStream.listen((rawMsg) {
        if (rawMsg is Map && rawMsg.containsKey('payload')) {
          final payload = rawMsg['payload'] as String;
          final topic = rawMsg['topic'] as String;

          final isEsp32 = topic.contains('esp32');
          final frame = isEsp32 ? JsonParser.parse(payload) : KvParser.parse(payload);

          if (frame != null && frame.data.isNotEmpty) {
            final eventBus = getIt<TransportEventBus>();
            final nowMs = DateTime.now().millisecondsSinceEpoch;

            frame.data.forEach((key, value) {
              eventBus.emit(TransportEvent(
                sourceId: frame.deviceId,
                key: key,
                value: value,
              ));

              eventBus.emit(TransportEvent(
                sourceId: frame.deviceId,
                key: '${key}_updated_at',
                value: nowMs,
              ));
            });
          }
        }
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _setupTransportListener();

    _eventBusSub = getIt<TransportEventBus>().stream.listen((event) {
      if (mounted) {
        setState(() {
          _variables[event.key] = event.value;
        });
      }
    });

    _loadDashboard();
  }

  @override
  void dispose() {
    _transportSub?.cancel();
    _eventBusSub?.cancel();

    for (final pending in _pendingSaves.values) {
      pending.timer.cancel();
      _repo.saveWidget(_uid, _profileId, pending.pageId, pending.widget).catchError((_) {});
    }
    _pendingSaves.clear();
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      var pages = await _repo.loadPages(_uid, _profileId);

      if (pages.isEmpty) {
        if (widget.profile.board == BoardType.sparki) {
          final sparkiPage = DashboardPage(
            id: 'page_sparki',
            title: 'Sparki Control',
            widgets: [
              JoystickWidget(
                id: 'joy_sparki',
                title: 'Movimiento Sparki',
                position: WidgetPosition(x: 0, y: 0, width: 8, height: 8),
                bindings: {'axis_x': 'JOY_X', 'axis_y': 'JOY_Y'},
                config: {'return_to_center': true},
              ),
              ButtonToggleWidget(
                id: 'btn_gripper',
                title: 'Pinzas (Gripper)',
                position: WidgetPosition(x: 8, y: 0, width: 4, height: 4),
                bindings: {'state': 'GRIPPER'},
                config: {'is_toggle': true},
              ),
            ],
          );
          _repo.savePage(_uid, _profileId, sparkiPage, 0).catchError(_onSaveError);
          for (final w in sparkiPage.widgets) {
            _repo.saveWidget(_uid, _profileId, sparkiPage.id, w).catchError(_onSaveError);
          }
          pages = [sparkiPage];
        } else {
          final firstPage = DashboardPage(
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
              id: 'slider_servo',
              title: 'Ángulo Servo Motor',
              position: WidgetPosition(x: 4, y: 0, width: 4, height: 3),
              bindings: {'value_output': 'servo'},
              config: {'min': 0.0, 'max': 180.0},
              onChanged: (val) {
                setState(() => _variables['servo'] = val);
                try {
                  final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
                  mqtt.send({
                    'topic': 'nexa/esp32_node_01/commands',
                    'payload': '{"cmd": "SET_SERVO", "target": "servo_1", "value": ${val.toInt()}}'
                  });
                } catch (_) {}
              },
            ),
            ButtonToggleWidget(
              id: 'btn_relay',
              title: 'Relé Principal',
              position: WidgetPosition(x: 8, y: 0, width: 4, height: 3),
              bindings: {'state': 'relay_1'},
              config: {'is_toggle': true},
              onPressed: (val) {
                setState(() => _variables['relay_1'] = val);
                try {
                  final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
                  mqtt.send({
                    'topic': 'nexa/esp32_node_01/commands',
                    'payload': '{"cmd": "SET_RELAY", "target": "relay_1", "value": $val}'
                  });
                } catch (_) {}
              },
            ),
            RpmGaugeWidget(
              id: 'gauge_rpm',
              title: 'Tacómetro Motor',
              position: WidgetPosition(x: 4, y: 3, width: 4, height: 4),
              bindings: {'value': 'rpm_val'},
              config: {'max_rpm': 8000.0, 'redline_rpm': 6500.0},
            ),
          ],
        );

        final secondPage = DashboardPage(
          id: 'page_telemetry',
          title: 'Telemetría & Gráficas',
          widgets: [
            RealtimeChartWidget(
              id: 'chart_temp',
              title: 'Temperatura ESP32 (°C)',
              position: WidgetPosition(x: 0, y: 0, width: 6, height: 4),
              bindings: {'data_input': 'temp'},
              config: {
                'formula': 'val',
                'buffer_size': 500,
                'visible_points': 50,
              },
            ),
            RealtimeChartWidget(
              id: 'chart_volt',
              title: 'Voltaje Batería ESP32 (V)',
              position: WidgetPosition(x: 6, y: 0, width: 6, height: 4),
              bindings: {'data_input': 'batt_volt'},
              config: {
                'formula': 'val',
                'buffer_size': 500,
                'visible_points': 50,
              },
            ),
            RealtimeChartWidget(
              id: 'chart_uno',
              title: 'Sensor Arduino KV (°C)',
              position: WidgetPosition(x: 0, y: 4, width: 12, height: 4),
              bindings: {'data_input': 'TEMP_SENS'},
              config: {
                'formula': 'val',
                'buffer_size': 500,
                'visible_points': 50,
              },
            ),
          ],
        );

        _repo.savePage(_uid, _profileId, firstPage, 0).catchError(_onSaveError);
        for (final w in firstPage.widgets) {
          _repo.saveWidget(_uid, _profileId, firstPage.id, w).catchError(_onSaveError);
        }

        _repo.savePage(_uid, _profileId, secondPage, 1).catchError(_onSaveError);
        for (final w in secondPage.widgets) {
          _repo.saveWidget(_uid, _profileId, secondPage.id, w).catchError(_onSaveError);
        }

        pages = [firstPage, secondPage];
        }
      }

      for (final page in pages) {
        for (var i = 0; i < page.widgets.length; i++) {
          page.widgets[i] = _withRuntimeHandlers(page.widgets[i]);
        }
      }

      if (!mounted) return;

      setState(() {
        _pages = pages;
        _tabController?.dispose();
        _tabController = TabController(length: pages.length, vsync: this);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  void _onSaveError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudo guardar: $error')),
    );
  }

  void _persistWidget(String pageId, DashboardWidgetContract w, {bool immediate = false}) {
    _pendingSaves.remove(w.id)?.timer.cancel();
    if (immediate) {
      _repo.saveWidget(_uid, _profileId, pageId, w).catchError(_onSaveError);
      return;
    }
    final timer = Timer(const Duration(milliseconds: 400), () {
      _pendingSaves.remove(w.id);
      _repo.saveWidget(_uid, _profileId, pageId, w).catchError(_onSaveError);
    });
    _pendingSaves[w.id] = _PendingSave(pageId, w, timer);
  }

  DashboardWidgetContract _rebuild(
    DashboardWidgetContract old, {
    String? title,
    WidgetPosition? position,
    Map<String, String>? bindings,
    Map<String, dynamic>? config,
  }) {
    final json = old.toJson();
    json['title'] = title ?? old.title;
    json['position'] = (position ?? old.position).toJson();
    json['bindings'] = bindings ?? old.bindings;
    json['config'] = config ?? old.config;

    final rebuilt = getIt<WidgetRegistry>().createFromJson(json) ?? old;
    return _withRuntimeHandlers(rebuilt);
  }

  DashboardWidgetContract _withRuntimeHandlers(DashboardWidgetContract w) {
    if (w is JoystickWidget) {
      final xKey = w.bindings['axis_x'] ?? 'JOY_X';
      final yKey = w.bindings['axis_y'] ?? 'JOY_Y';
      return JoystickWidget(
        id: w.id,
        title: w.title,
        position: w.position,
        bindings: w.bindings,
        config: w.config,
        onChanged: (x, y) {
          setState(() {
            _variables[xKey] = x;
            _variables[yKey] = y;
          });
          try {
            if (widget.profile.board == BoardType.sparki) {
               final ble = getIt<HardwareTransport>(instanceName: 'ble');
               String cmd = 'S';
               if (y > 0.5) cmd = 'F';
               else if (y < -0.5) cmd = 'B';
               else if (x > 0.5) cmd = 'R';
               else if (x < -0.5) cmd = 'L';
               ble.send(cmd);
            }
          } catch (_) {}
        },
      );
    } else if (w is SliderWidget) {
      final key = w.bindings['value_output'] ?? 'servo';
      return SliderWidget(
        id: w.id,
        title: w.title,
        position: w.position,
        bindings: w.bindings,
        config: w.config,
        onChanged: (val) {
          setState(() => _variables[key] = val);
          try {
            final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
            mqtt.send({
              'topic': 'nexa/esp32_node_01/commands',
              'payload': '{"cmd": "SET_SERVO", "target": "servo_1", "value": ${val.toInt()}}'
            });
          } catch (_) {}
        },
      );
    } else if (w is ButtonToggleWidget) {
      final key = w.bindings['state'] ?? 'relay_1';
      return ButtonToggleWidget(
        id: w.id,
        title: w.title,
        position: w.position,
        bindings: w.bindings,
        config: w.config,
        onPressed: (val) {
          setState(() => _variables[key] = val);
          try {
            if (widget.profile.board == BoardType.sparki) {
               final ble = getIt<HardwareTransport>(instanceName: 'ble');
               ble.send(val ? 'C' : 'O');
            } else {
               final mqtt = getIt<HardwareTransport>(instanceName: 'mqtt');
               mqtt.send({
                 'topic': 'nexa/esp32_node_01/commands',
                 'payload': '{"cmd": "SET_RELAY", "target": "relay_1", "value": $val}'
               });
            }
          } catch (_) {}
        },
      );
    }
    return w;
  }

  void _addNewPage() {
    final newPage = DashboardPage(
      id: 'page_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Vista ${_pages.length + 1}',
      widgets: [],
    );

    setState(() {
      _pages.add(newPage);
      _tabController?.dispose();
      _tabController = TabController(length: _pages.length, vsync: this, initialIndex: _pages.length - 1);
    });

    _repo.savePage(_uid, _profileId, newPage, _pages.length - 1).catchError(_onSaveError);
  }

  void _addNewWidgetToCurrentPage() async {
    final selectedWidget = await WidgetPickerDialog.show(context);
    if (selectedWidget == null || !mounted) return;

    var widgetToAdd = selectedWidget;

    List<HardwareModule> modules = [];
    try {
      final all = await getIt<ModuleRepository>().getModules(_uid, _profileId);
      modules = all.where((m) => m.kind.widgetType == selectedWidget.type).toList();
    } catch (_) {}

    if (modules.isNotEmpty && mounted) {
      final module = await ModuleLinkDialog.show(context, modules);
      if (module != null) {
        widgetToAdd = _rebuild(
          selectedWidget,
          title: module.name,
          bindings: module.variables,
          config: {...selectedWidget.config, ...module.toWidgetConfig()},
        );
      }
    }
    if (!mounted) return;

    final currentPage = _pages[_tabController!.index];
    setState(() => currentPage.widgets.add(_withRuntimeHandlers(widgetToAdd)));
    _persistWidget(currentPage.id, widgetToAdd, immediate: true);
  }

  void _onWidgetPositionChanged(DashboardPage page, String widgetId, WidgetPosition newPosition) {
    final index = page.widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;
    final updated = _rebuild(page.widgets[index], position: newPosition);
    setState(() => page.widgets[index] = updated);
    _persistWidget(page.id, updated);
  }

  Future<void> _onWidgetConfigureTap(DashboardPage page, DashboardWidgetContract widgetData) async {
    final newConfig = await WidgetConfigDialog.show(context, widgetData);
    if (newConfig == null) return;
    final index = page.widgets.indexWhere((w) => w.id == widgetData.id);
    if (index == -1) return;
    final updated = _rebuild(
      page.widgets[index],
      title: newConfig['title'],
      bindings: Map<String, String>.from(newConfig['bindings']),
      config: Map<String, dynamic>.from(newConfig['config']),
    );
    setState(() => page.widgets[index] = updated);
    _persistWidget(page.id, updated);
  }

  void _onWidgetDeleteTap(DashboardPage page, String widgetId) {
    final index = page.widgets.indexWhere((w) => w.id == widgetId);
    if (index == -1) return;
    final removed = page.widgets.removeAt(index);
    setState(() {});
    _pendingSaves.remove(widgetId)?.timer.cancel();
    _repo.deleteWidget(_uid, _profileId, removed.id).catchError(_onSaveError);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.profile.name)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error al cargar: $_loadError', style: const TextStyle(color: Colors.redAccent)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _loadDashboard, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      drawer: AppDrawer(profile: widget.profile),
      appBar: AppBar(
        title: Text(widget.profile.name),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(widget.profile.transport == TransportKind.ble ? Icons.bluetooth : Icons.wifi_tethering, color: Colors.blueAccent),
            tooltip: 'Configurar Conexión Hardware',
            onPressed: () => ConnectionSettingsDialog.show(context, widget.profile),
          ),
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
        bottom: _pages.isNotEmpty
            ? PreferredSize(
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
              )
            : null,
      ),
      body: _pages.isEmpty
          ? const Center(child: Text('Sin vistas disponibles'))
          : TabBarView(
              controller: _tabController,
              children: [
                for (final page in _pages)
                  CustomCanvas(
                    widgets: page.widgets,
                    currentVariables: _variables,
                    isDesignMode: isDesignMode,
                    onWidgetPositionChanged: (widgetId, newPosition) => _onWidgetPositionChanged(page, widgetId, newPosition),
                    onWidgetConfigureTap: (widgetData) => _onWidgetConfigureTap(page, widgetData),
                    onWidgetDeleteTap: (widgetId) => _onWidgetDeleteTap(page, widgetId),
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
