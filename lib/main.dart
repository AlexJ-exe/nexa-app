import 'dart:async';
import 'package:flutter/material.dart';
import 'core/constants.dart';
import 'core/di/firebase_locator.dart';
import 'core/di/service_locator.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/widgets/widget_contract.dart';
import 'core/widgets/widget_registry.dart';
import 'features/auth/presentation/app_drawer.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/presentation/firebase_setup_screen.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/canvas/models/dashboard_page.dart';
import 'features/canvas/presentation/custom_canvas.dart';
import 'features/canvas/presentation/module_link_dialog.dart';
import 'features/canvas/presentation/widget_picker_dialog.dart';
import 'features/canvas/presentation/widget_config_dialog.dart';
import 'features/canvas/repositories/dashboard_repository.dart';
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
  };

  List<DashboardPage> _pages = [];
  TabController? _tabController;
  bool _loading = true;
  String? _loadError;

  final Map<String, _PendingSave> _pendingSaves = {};

  String get _uid => getIt<AuthRepository>().currentUid!;
  String get _profileId => widget.profile.id;
  DashboardRepository get _repo => getIt<DashboardRepository>();

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void dispose() {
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
        final first = DashboardPage(
          id: 'page_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Vista 1',
          widgets: [],
        );
        _repo.savePage(_uid, _profileId, first, 0).catchError(_onSaveError);
        pages = [first];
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
    if (w is SliderWidget) {
      final key = w.bindings['value_output'] ?? 'slider_val';
      return SliderWidget(
        id: w.id,
        title: w.title,
        position: w.position,
        bindings: w.bindings,
        config: w.config,
        onChanged: (val) => setState(() => _variables[key] = val),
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
    } catch (_) {
    }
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
    _persistWidget(page.id, updated, immediate: true);
  }

  void _onWidgetDeleteTap(DashboardPage page, String widgetId) {
    setState(() => page.widgets.removeWhere((w) => w.id == widgetId));
    _pendingSaves.remove(widgetId)?.timer.cancel();
    _repo.deleteWidget(_uid, _profileId, widgetId).catchError(_onSaveError);
  }



  @override
  Widget build(BuildContext context) {
    if (_loading || _loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.profile.name)),
        body: Center(
          child: _loadError == null
              ? const CircularProgressIndicator()
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No se pudo cargar el dashboard:\n$_loadError', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadDashboard, child: const Text('Reintentar')),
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
              onWidgetPositionChanged: (widgetId, newPosition) =>
                  _onWidgetPositionChanged(page, widgetId, newPosition),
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
