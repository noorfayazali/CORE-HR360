import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:hr360/services/security_service.dart';

class ErrorHandlerService {
  static final ErrorHandlerService _instance = ErrorHandlerService._internal();
  factory ErrorHandlerService() => _instance;
  ErrorHandlerService._internal();

  final Logger _logger = Logger(
    filter: ProductionFilter(),
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 5,
      lineLength: 120,
      colors: !kReleaseMode,
      printEmojis: !kReleaseMode,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  final SecurityService _securityService = SecurityService();

  // Initialize error handling
  void initialize() {
    // Set up global error handling
    FlutterError.onError = (FlutterErrorDetails details) {
      handleFlutterError(details);
    };

    // Handle platform dispatcher errors
    PlatformDispatcher.instance.onError = (error, stack) {
      handlePlatformError(error, stack);
      return true;
    };

    _logger.i('Error handler service initialized');
  }

  // Handle Flutter framework errors
  void handleFlutterError(FlutterErrorDetails details) {
    final sanitizedError = _sanitizeError(details.toString());
    
    if (kReleaseMode) {
      // In production, log securely without exposing sensitive info
      _logSecureError(
        'Flutter Error',
        sanitizedError,
        details.stack,
        severity: ErrorSeverity.high,
      );
    } else {
      // In debug mode, show full error details
      _logger.e('Flutter Error: ${details.summary}', 
        error: details.exception, 
        stackTrace: details.stack);
      FlutterError.presentError(details);
    }
  }

  // Handle platform errors
  void handlePlatformError(Object error, StackTrace stack) {
    final sanitizedError = _sanitizeError(error.toString());
    
    _logSecureError(
      'Platform Error',
      sanitizedError,
      stack,
      severity: ErrorSeverity.high,
    );
  }

  // Handle network errors
  void handleNetworkError(dynamic error, {String? context}) {
    final sanitizedError = _sanitizeError(error.toString());
    final errorType = _categorizeNetworkError(error);
    
    _logSecureError(
      'Network Error',
      sanitizedError,
      StackTrace.current,
      severity: ErrorSeverity.medium,
      context: context,
      errorType: errorType,
    );

    // Check for potential security threats
    if (_isSecurityThreat(error)) {
      _securityService.logSecurityEvent(
        'Potential security threat detected',

        details: {
          'error_type': errorType,
          'context': context,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    }
  }

  // Handle authentication errors
  void handleAuthError(dynamic error, {String? userId}) {
    final sanitizedError = _sanitizeError(error.toString());
    
    _logSecureError(
      'Authentication Error',
      sanitizedError,
      StackTrace.current,
      severity: ErrorSeverity.high,
      context: 'Authentication',
    );

    _securityService.logSecurityEvent(
      'Authentication error occurred',

      details: {
        'user_id': userId,
        'error_type': _categorizeAuthError(error),
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Handle validation errors
  void handleValidationError(String field, String error, {Map<String, dynamic>? context}) {
    final sanitizedError = _sanitizeError(error);
    
    _logSecureError(
      'Validation Error',
      'Field: $field, Error: $sanitizedError',
      StackTrace.current,
      severity: ErrorSeverity.low,
      context: 'Validation',
    );
  }

  // Handle business logic errors
  void handleBusinessError(String operation, dynamic error, {Map<String, dynamic>? context}) {
    final sanitizedError = _sanitizeError(error.toString());
    
    _logSecureError(
      'Business Logic Error',
      'Operation: $operation, Error: $sanitizedError',
      StackTrace.current,
      severity: ErrorSeverity.medium,
      context: 'Business Logic',
    );
  }

  // Show user-friendly error messages
  void showUserError(BuildContext context, UserErrorType errorType, {String? customMessage}) {
    final message = customMessage ?? _getUserErrorMessage(errorType);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _getErrorColor(errorType),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  // Show error dialog
  void showErrorDialog(BuildContext context, UserErrorType errorType, {String? customMessage}) {
    final message = customMessage ?? _getUserErrorMessage(errorType);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(_getErrorIcon(errorType), color: _getErrorColor(errorType)),
            const SizedBox(width: 8),
            const Text('Error'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Private methods
  void _logSecureError(
    String type,
    String message,
    StackTrace? stack, {
    ErrorSeverity severity = ErrorSeverity.medium,
    String? context,
    String? errorType,
  }) {
    final logData = {
      'type': type,
      'message': message,
      'severity': severity.name,
      'context': context,
      'error_type': errorType,
      'timestamp': DateTime.now().toIso8601String(),
      'platform': Platform.operatingSystem,
      'debug_mode': kDebugMode,
    };

    switch (severity) {
      case ErrorSeverity.low:
        _logger.w('$type: $message', error: logData);
        break;
      case ErrorSeverity.medium:
        _logger.e('$type: $message', error: logData);
        break;
      case ErrorSeverity.high:
        _logger.f('$type: $message', error: logData, stackTrace: stack);
        break;
    }
  }

  String _sanitizeError(String error) {
    // Remove sensitive information from error messages
    return error
        .replaceAll(RegExp(r'password[=:]\s*[^\s,}]+', caseSensitive: false), 'password=***')
        .replaceAll(RegExp(r'token[=:]\s*[^\s,}]+', caseSensitive: false), 'token=***')
        .replaceAll(RegExp(r'key[=:]\s*[^\s,}]+', caseSensitive: false), 'key=***')
        .replaceAll(RegExp(r'secret[=:]\s*[^\s,}]+', caseSensitive: false), 'secret=***')
        .replaceAll(RegExp(r'apikey[=:]\s*[^\s,}]+', caseSensitive: false), 'apikey=***')
        .replaceAll(RegExp(r'\b\d{4,}\b'), '****'); // Hide long numbers (could be IDs, tokens, etc.)
  }

  String _categorizeNetworkError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('timeout')) return 'timeout';
    if (errorString.contains('connection')) return 'connection';
    if (errorString.contains('ssl') || errorString.contains('certificate')) return 'ssl';
    if (errorString.contains('403') || errorString.contains('forbidden')) return 'forbidden';
    if (errorString.contains('401') || errorString.contains('unauthorized')) return 'unauthorized';
    if (errorString.contains('404') || errorString.contains('not found')) return 'not_found';
    if (errorString.contains('429') || errorString.contains('rate limit')) return 'rate_limit';
    if (errorString.contains('500') || errorString.contains('server error')) return 'server_error';
    
    return 'unknown';
  }

  String _categorizeAuthError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('invalid credentials')) return 'invalid_credentials';
    if (errorString.contains('expired')) return 'token_expired';
    if (errorString.contains('biometric')) return 'biometric_failed';
    if (errorString.contains('locked')) return 'account_locked';
    if (errorString.contains('network')) return 'network_error';
    
    return 'unknown';
  }

  bool _isSecurityThreat(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    return errorString.contains('injection') ||
           errorString.contains('script') ||
           errorString.contains('xss') ||
           errorString.contains('csrf') ||
           errorString.contains('unauthorized access') ||
           errorString.contains('security violation');
  }

  String _getUserErrorMessage(UserErrorType errorType) {
    switch (errorType) {
      case UserErrorType.networkError:
        return 'Network connection error. Please check your internet connection and try again.';
      case UserErrorType.serverError:
        return 'Server error occurred. Please try again later.';
      case UserErrorType.authenticationError:
        return 'Authentication failed. Please check your credentials and try again.';
      case UserErrorType.validationError:
        return 'Please check the information you entered and try again.';
      case UserErrorType.permissionError:
        return 'You don\'t have permission to perform this action.';
      case UserErrorType.timeoutError:
        return 'Request timed out. Please try again.';
      case UserErrorType.fileError:
        return 'File operation failed. Please check the file and try again.';
      case UserErrorType.unknown:
        return 'An unexpected error occurred. Please try again.';
    }
  }

  Color _getErrorColor(UserErrorType errorType) {
    switch (errorType) {
      case UserErrorType.networkError:
      case UserErrorType.timeoutError:
        return Colors.orange;
      case UserErrorType.serverError:
      case UserErrorType.authenticationError:
      case UserErrorType.permissionError:
        return Colors.red;
      case UserErrorType.validationError:
        return Colors.amber;
      case UserErrorType.fileError:
        return Colors.blue;
      case UserErrorType.unknown:
        return Colors.grey;
    }
  }

  IconData _getErrorIcon(UserErrorType errorType) {
    switch (errorType) {
      case UserErrorType.networkError:
        return Icons.wifi_off;
      case UserErrorType.serverError:
        return Icons.error;
      case UserErrorType.authenticationError:
        return Icons.lock;
      case UserErrorType.validationError:
        return Icons.warning;
      case UserErrorType.permissionError:
        return Icons.block;
      case UserErrorType.timeoutError:
        return Icons.timer;
      case UserErrorType.fileError:
        return Icons.folder_off;
      case UserErrorType.unknown:
        return Icons.help;
    }
  }
}

enum ErrorSeverity { low, medium, high }

enum UserErrorType {
  networkError,
  serverError,
  authenticationError,
  validationError,
  permissionError,
  timeoutError,
  fileError,
  unknown,
}
