import 'package:flutter/foundation.dart';

class AppLogger {
  static void log(String message, [dynamic error, StackTrace? stackTrace]) {
    final timestamp = DateTime.now().toIso8601String();
    debugPrint("[$timestamp] [INFO] $message");
    if (error != null) {
      debugPrint("[$timestamp] [ERROR] $error");
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }
  }

  static void info(String message) => log(message);
  static void error(String message, [dynamic error, StackTrace? stack]) =>
      log(message, error, stack);
}
