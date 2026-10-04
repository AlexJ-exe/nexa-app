import 'package:flutter_test/flutter_test.dart';
import 'package:nexa/core/widgets/widget_contract.dart';
import 'package:nexa/features/canvas/models/device_class.dart';
import 'package:nexa/features/canvas/utils/grid_snapper.dart';

void main() {
  group('Grid Snapper Tests', () {
    test('Snap drag pixel offset to grid cell coordinates', () {
      final initialPos = WidgetPosition(x: 0, y: 0, width: 4, height: 4);

      // Drag to pixels (e.g. columnWidth = 50, rowHeight = 60)
      final dragOffset = const Offset(105, 122); // 105 / 50 = 2.1 -> 2, 122 / 60 = 2.03 -> 2
      final snapped = GridSnapper.snapDragToGrid(
        dragPixelOffset: dragOffset,
        currentPosition: initialPos,
        columnWidth: 50.0,
        rowHeight: 60.0,
        totalGridColumns: 12,
      );

      expect(snapped.x, equals(2));
      expect(snapped.y, equals(2));
      expect(snapped.width, equals(4));
      expect(snapped.height, equals(4));
    });

    test('Device class detection based on screen width', () {
      expect(DeviceClass.fromWidth(400), equals(DeviceClass.phone));
      expect(DeviceClass.fromWidth(800), equals(DeviceClass.tablet));
      expect(DeviceClass.fromWidth(1200), equals(DeviceClass.desktop));
    });

    test('Apply device class overrides if present', () {
      final defaultPos = WidgetPosition(x: 0, y: 0, width: 4, height: 4);
      final overrides = {
        'phone': {'x': 0, 'y': 0, 'width': 12, 'height': 6},
      };

      final effectivePhonePos = GridSnapper.getEffectivePosition(defaultPos, overrides, DeviceClass.phone);
      expect(effectivePhonePos.width, equals(12));
      expect(effectivePhonePos.height, equals(6));

      final effectiveDesktopPos = GridSnapper.getEffectivePosition(defaultPos, overrides, DeviceClass.desktop);
      expect(effectiveDesktopPos.width, equals(4));
    });
  });
}
