import 'dart:ui';
import '../../../core/widgets/widget_contract.dart';
import '../models/device_class.dart';

/// Helper for snapping drag offsets to grid coordinates and applying device class overrides
class GridSnapper {
  /// Calculate effective widget position considering device class overrides
  static WidgetPosition getEffectivePosition(
    WidgetPosition defaultPosition,
    Map<String, dynamic>? positionOverrides,
    DeviceClass deviceClass,
  ) {
    if (positionOverrides != null && positionOverrides.containsKey(deviceClass.toKey())) {
      final overrideMap = positionOverrides[deviceClass.toKey()] as Map<String, dynamic>;
      return WidgetPosition.fromJson(overrideMap);
    }
    return defaultPosition;
  }

  /// Convert pixel offset to snapped grid cell coordinates (x, y)
  static WidgetPosition snapDragToGrid({
    required Offset dragPixelOffset,
    required WidgetPosition currentPosition,
    required double columnWidth,
    required double rowHeight,
    required int totalGridColumns,
  }) {
    int snappedX = (dragPixelOffset.dx / columnWidth).round().clamp(0, totalGridColumns - currentPosition.width);
    int snappedY = (dragPixelOffset.dy / rowHeight).round().clamp(0, 50);

    return WidgetPosition(
      x: snappedX,
      y: snappedY,
      width: currentPosition.width,
      height: currentPosition.height,
    );
  }

  /// Convert grid dimensions (width, height) in cells to pixel Size
  static Size gridToPixelSize({
    required int gridWidth,
    required int gridHeight,
    required double columnWidth,
    required double rowHeight,
  }) {
    return Size(
      gridWidth * columnWidth,
      gridHeight * rowHeight,
    );
  }
}
