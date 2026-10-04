import 'package:flutter/material.dart';

/// Screen class category for responsive canvas reflow and overrides
enum DeviceClass {
  phone,
  tablet,
  desktop;

  /// Detect device class based on screen width
  static DeviceClass fromWidth(double width) {
    if (width < 600) {
      return DeviceClass.phone;
    } else if (width < 1100) {
      return DeviceClass.tablet;
    } else {
      return DeviceClass.desktop;
    }
  }

  /// Convert enum to JSON string key
  String toKey() => name;
}
