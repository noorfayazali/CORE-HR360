import 'dart:developer' as developer;

enum LogLevel { debug, info, warning, error }

class Logger {
  static const String _name = 'HR360';
  
  static void debug(String message) => _log(LogLevel.debug, message);
  static void info(String message) => _log(LogLevel.info, message);
  static void warning(String message, [dynamic error]) => _log(LogLevel.warning, message, error);
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.error, message, error, stackTrace);
  }

  static void _log(LogLevel level, String message, [dynamic error, StackTrace? stackTrace]) {
    final prefix = _getPrefix(level);
    final fullMessage = '$_name: $prefix $message';
    
    switch (level) {
      case LogLevel.debug:
        developer.log(fullMessage, level: 500, name: _name);
        break;
      case LogLevel.info:
        developer.log(fullMessage, level: 800, name: _name);
        break;
      case LogLevel.warning:
        developer.log(fullMessage, level: 900, name: _name, error: error);
        break;
      case LogLevel.error:
        if (error != null) {
          developer.log(fullMessage, level: 1000, name: _name, error: error, stackTrace: stackTrace);
        } else {
          developer.log(fullMessage, level: 1000, name: _name);
        }
        break;
    }
  }

  static String _getPrefix(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return '🐛';
      case LogLevel.info:
        return 'ℹ️';
      case LogLevel.warning:
        return '⚠️';
      case LogLevel.error:
        return '❌';
    }
  }
}
