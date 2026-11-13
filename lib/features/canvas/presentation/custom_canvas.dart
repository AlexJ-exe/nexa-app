import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/widgets/widget_contract.dart';
import '../models/device_class.dart';
import '../utils/grid_snapper.dart';

/// Canvas controller for managing widget layout state and mode
class CustomCanvas extends StatefulWidget {
  final List<DashboardWidgetContract> widgets;
  final Map<String, dynamic> currentVariables;
  final bool isDesignMode;
  final int totalColumns;
  final double rowHeight;
  final Function(String widgetId, WidgetPosition newPosition)? onWidgetPositionChanged;
  final Function(DashboardWidgetContract widget)? onWidgetConfigureTap;
  final Function(String widgetId)? onWidgetDeleteTap;

  const CustomCanvas({
    super.key,
    required this.widgets,
    required this.currentVariables,
    this.isDesignMode = false,
    this.totalColumns = AppConstants.defaultGridColumns,
    this.rowHeight = AppConstants.defaultRowHeight,
    this.onWidgetPositionChanged,
    this.onWidgetConfigureTap,
    this.onWidgetDeleteTap,
  });

  @override
  State<CustomCanvas> createState() => _CustomCanvasState();
}

class _CustomCanvasState extends State<CustomCanvas> {
  bool _isInteracting = false;

  void _setInteracting(bool interacting) {
    if (_isInteracting != interacting) {
      setState(() => _isInteracting = interacting);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasWidth = constraints.maxWidth;
        final columnWidth = canvasWidth / widget.totalColumns;
        final deviceClass = DeviceClass.fromWidth(canvasWidth);

        // Find max Y for canvas height calculation
        double maxY = 10;
        for (final w in widget.widgets) {
          final pos = GridSnapper.getEffectivePosition(w.position, w.config['position_overrides'], deviceClass);
          final bottomY = pos.y + pos.height;
          if (bottomY > maxY) maxY = bottomY.toDouble();
        }
        final canvasHeight = (maxY + 6) * widget.rowHeight;

        return SingleChildScrollView(
          physics: _isInteracting ? const NeverScrollableScrollPhysics() : const AlwaysScrollableScrollPhysics(),
          child: Container(
            width: canvasWidth,
            height: canvasHeight,
            color: widget.isDesignMode ? Colors.blueGrey.withAlpha(15) : Colors.transparent,
            child: Stack(
              children: [
                // Render grid background guidelines in Design Mode
                if (widget.isDesignMode)
                  _GridPainterWidget(
                    columns: widget.totalColumns,
                    columnWidth: columnWidth,
                    rowHeight: widget.rowHeight,
                    canvasHeight: canvasHeight,
                  ),

                // Render Canvas Widgets
                for (final dashboardWidget in widget.widgets)
                  _CanvasWidgetWrapper(
                    key: ValueKey(dashboardWidget.id),
                    dashboardWidget: dashboardWidget,
                    currentVariables: widget.currentVariables,
                    isDesignMode: widget.isDesignMode,
                    columnWidth: columnWidth,
                    rowHeight: widget.rowHeight,
                    totalColumns: widget.totalColumns,
                    deviceClass: deviceClass,
                    onPositionChanged: widget.onWidgetPositionChanged,
                    onConfigureTap: widget.onWidgetConfigureTap,
                    onDeleteTap: widget.onWidgetDeleteTap,
                    onInteractionChanged: _setInteracting,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Canvas Widget Positioned Wrapper handling Drag, Resize, and Execution
class _CanvasWidgetWrapper extends StatefulWidget {
  final DashboardWidgetContract dashboardWidget;
  final Map<String, dynamic> currentVariables;
  final bool isDesignMode;
  final double columnWidth;
  final double rowHeight;
  final int totalColumns;
  final DeviceClass deviceClass;
  final Function(String widgetId, WidgetPosition newPosition)? onPositionChanged;
  final Function(DashboardWidgetContract widget)? onConfigureTap;
  final Function(String widgetId)? onDeleteTap;
  final ValueChanged<bool>? onInteractionChanged;

  const _CanvasWidgetWrapper({
    super.key,
    required this.dashboardWidget,
    required this.currentVariables,
    required this.isDesignMode,
    required this.columnWidth,
    required this.rowHeight,
    required this.totalColumns,
    required this.deviceClass,
    this.onPositionChanged,
    this.onConfigureTap,
    this.onDeleteTap,
    this.onInteractionChanged,
  });

  @override
  State<_CanvasWidgetWrapper> createState() => _CanvasWidgetWrapperState();
}

class _CanvasWidgetWrapperState extends State<_CanvasWidgetWrapper> {
  late WidgetPosition _currentPos;
  double _accumulatedDragX = 0;
  double _accumulatedDragY = 0;
  double _accumulatedResizeDx = 0;
  double _accumulatedResizeDy = 0;

  @override
  void initState() {
    super.initState();
    _currentPos = GridSnapper.getEffectivePosition(
      widget.dashboardWidget.position,
      widget.dashboardWidget.config['position_overrides'],
      widget.deviceClass,
    );
  }

  @override
  void didUpdateWidget(covariant _CanvasWidgetWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Prevent UI rebounce by only updating when real contract changes
    final changed = oldWidget.dashboardWidget.position != widget.dashboardWidget.position ||
        oldWidget.dashboardWidget.config != widget.dashboardWidget.config ||
        oldWidget.deviceClass != widget.deviceClass;

    if (changed) {
      _currentPos = GridSnapper.getEffectivePosition(
        widget.dashboardWidget.position,
        widget.dashboardWidget.config['position_overrides'],
        widget.deviceClass,
      );
    }
  }

  void _onDragStart(DragStartDetails details) {
    _accumulatedDragX = 0;
    _accumulatedDragY = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _accumulatedDragX += details.delta.dx;
    _accumulatedDragY += details.delta.dy;

    int dxCells = (_accumulatedDragX / widget.columnWidth).truncate();
    int dyCells = (_accumulatedDragY / widget.rowHeight).truncate();

    if (dxCells != 0 || dyCells != 0) {
      final newX = (_currentPos.x + dxCells).clamp(0, widget.totalColumns - _currentPos.width);
      final newY = (_currentPos.y + dyCells).clamp(0, 100);

      if (newX != _currentPos.x || newY != _currentPos.y) {
        _accumulatedDragX -= dxCells * widget.columnWidth;
        _accumulatedDragY -= dyCells * widget.rowHeight;

        final newPos = WidgetPosition(
          x: newX,
          y: newY,
          width: _currentPos.width,
          height: _currentPos.height,
        );

        setState(() => _currentPos = newPos);
        widget.onPositionChanged?.call(widget.dashboardWidget.id, newPos);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final leftPixel = _currentPos.x * widget.columnWidth;
    final topPixel = _currentPos.y * widget.rowHeight;
    final widthPixel = _currentPos.width * widget.columnWidth;
    final heightPixel = _currentPos.height * widget.rowHeight;

    return Positioned(
      left: leftPixel,
      top: topPixel,
      width: widthPixel,
      height: heightPixel,
      child: Listener(
        onPointerDown: widget.isDesignMode ? (_) => widget.onInteractionChanged?.call(true) : null,
        onPointerUp: (_) => widget.onInteractionChanged?.call(false),
        onPointerCancel: (_) => widget.onInteractionChanged?.call(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: widget.isDesignMode ? _onDragStart : null,
          onPanUpdate: widget.isDesignMode ? _onDragUpdate : null,
          child: Container(
            decoration: widget.isDesignMode
                ? BoxDecoration(
                    border: Border.all(color: Colors.amberAccent.withAlpha(220), width: 2.0),
                    borderRadius: BorderRadius.circular(6),
                  )
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Core Widget UI
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: widget.isDesignMode,
                    child: widget.dashboardWidget.buildWidget(context, widget.currentVariables),
                  ),
                ),

                // Invisible Drag Shield for Design Mode
                if (widget.isDesignMode)
                  Positioned.fill(
                    child: Container(color: Colors.transparent),
                  ),

                // Design Mode Edit Overlay & Controls
                if (widget.isDesignMode) ...[
                  // Top-Left Delete Button
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(200),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.delete_forever, size: 18, color: Colors.redAccent),
                        tooltip: 'Eliminar Módulo',
                        onPressed: () => widget.onDeleteTap?.call(widget.dashboardWidget.id),
                      ),
                    ),
                  ),
                  // Top-Right Settings Button
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(200),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.settings, size: 18, color: Colors.blueAccent),
                        tooltip: 'Configurar Módulo',
                        onPressed: () => widget.onConfigureTap?.call(widget.dashboardWidget),
                      ),
                    ),
                  ),
                  // Bottom-Right Corner Resize Handle
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: GestureDetector(
                      onPanStart: (_) {
                        _accumulatedResizeDx = 0;
                        _accumulatedResizeDy = 0;
                      },
                      onPanUpdate: (details) {
                        _accumulatedResizeDx += details.delta.dx;
                        _accumulatedResizeDy += details.delta.dy;
                        int newWidth = (_currentPos.width + (_accumulatedResizeDx / widget.columnWidth)).round().clamp(2, widget.totalColumns - _currentPos.x);
                        int newHeight = (_currentPos.height + (_accumulatedResizeDy / widget.rowHeight)).round().clamp(2, 20);

                        if (newWidth != _currentPos.width || newHeight != _currentPos.height) {
                          _accumulatedResizeDx = 0;
                          _accumulatedResizeDy = 0;
                          final newPos = WidgetPosition(
                            x: _currentPos.x,
                            y: _currentPos.y,
                            width: newWidth,
                            height: newHeight,
                          );
                          setState(() => _currentPos = newPos);
                          widget.onPositionChanged?.call(widget.dashboardWidget.id, newPos);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.aspect_ratio, size: 16, color: Colors.black),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Painter widget for rendering invisible design grid lines
class _GridPainterWidget extends StatelessWidget {
  final int columns;
  final double columnWidth;
  final double rowHeight;
  final double canvasHeight;

  const _GridPainterWidget({
    required this.columns,
    required this.columnWidth,
    required this.rowHeight,
    required this.canvasHeight,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(columns * columnWidth, canvasHeight),
      painter: _GridPainter(columns: columns, columnWidth: columnWidth, rowHeight: rowHeight),
    );
  }
}

class _GridPainter extends CustomPainter {
  final int columns;
  final double columnWidth;
  final double rowHeight;

  _GridPainter({required this.columns, required this.columnWidth, required this.rowHeight});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blueGrey.withAlpha(38)
      ..strokeWidth = 0.5;

    for (int i = 0; i <= columns; i++) {
      final x = i * columnWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    final totalRows = (size.height / rowHeight).ceil();
    for (int j = 0; j <= totalRows; j++) {
      final y = j * rowHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.columnWidth != columnWidth || oldDelegate.rowHeight != rowHeight;
}
