/// Global Constants for Universal Hardware Dashboard (nexa)
class AppConstants {
  static const String appName = 'Universal Hardware Dashboard';
  static const String appVersion = '0.0.1';
  
  /// Schema version for JSON profiles
  static const String currentSchemaVersion = '2.1';
  
  /// Grid Layout Defaults
  static const int defaultGridColumns = 12;
  static const double defaultRowHeight = 60.0;
  
  /// Transport Timeouts & Retry Limits
  static const int commandAckTimeoutMs = 2000;
  static const int maxCommandRetries = 3;
}
