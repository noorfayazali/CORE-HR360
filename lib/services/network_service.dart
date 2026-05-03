import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:hr360/services/security_service.dart';
import 'dart:convert';

class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  late final Dio _dio;
  final SecurityService _securityService = SecurityService();
  final Logger _logger = Logger();
  bool _isInitialized = false;

  // API Configuration
  static const String _baseUrl =
      kDebugMode ? 'https://dev-api.hr360.com' : 'https://api.hr360.com';

  static const Duration _connectTimeout = Duration(seconds: 30);
  static const Duration _receiveTimeout = Duration(seconds: 30);
  static const Duration _sendTimeout = Duration(seconds: 30);

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: _connectTimeout,
      receiveTimeout: _receiveTimeout,
      sendTimeout: _sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'User-Agent': 'HR360/1.0.0',
        'X-Requested-With': 'XMLHttpRequest',
      },
    ));

    // Add interceptors
    _dio.interceptors.add(_createAuthInterceptor());
    _dio.interceptors.add(_createLoggingInterceptor());
    _dio.interceptors.add(_createSecurityInterceptor());
    _dio.interceptors.add(_createErrorInterceptor());

    // Configure certificate pinning for production
    if (!kDebugMode) {
      _configureCertificatePinning();
    }

    _logger.i('Network service initialized');
  }

  // Authentication interceptor
  Interceptor _createAuthInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add authentication token if available
        final token = await _securityService.getSecureData('auth_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        // Add device fingerprint
        final deviceInfo = await _securityService.getDeviceInfo();
        options.headers['X-Device-ID'] = deviceInfo['androidId'] ??
            deviceInfo['identifierForVendor'] ??
            'web-client';

        handler.next(options);
      },
      onResponse: (response, handler) async {
        // Handle token refresh if needed
        final newToken = response.headers.value('X-New-Token');
        if (newToken != null) {
          await _securityService.storeSecureData('auth_token', jsonEncode({'token': newToken}));
        }
        handler.next(response);
      },
    );
  }

  // Security interceptor
  Interceptor _createSecurityInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        // Add security headers
        options.headers.addAll({
          'X-Frame-Options': 'DENY',
          'X-Content-Type-Options': 'nosniff',
          'X-XSS-Protection': '1; mode=block',
          'Strict-Transport-Security': 'max-age=31536000; includeSubDomains',
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        });

        // Add request timestamp and nonce
        final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        final nonce = _securityService.generateSecureToken();
        options.headers['X-Timestamp'] = timestamp;
        options.headers['X-Nonce'] = nonce;

        handler.next(options);
      },
      onResponse: (response, handler) {
        // Validate response security headers
        _validateSecurityHeaders(response);
        handler.next(response);
      },
    );
  }

  // Logging interceptor
  Interceptor _createLoggingInterceptor() {
    return LogInterceptor(
      request: kDebugMode,
      requestHeader: kDebugMode,
      requestBody: kDebugMode,
      responseHeader: kDebugMode,
      responseBody: kDebugMode,
      error: true,
      logPrint: (object) {
        if (kDebugMode) {
          _logger.d(object);
        }
      },
    );
  }

  // Error handling interceptor
  Interceptor _createErrorInterceptor() {
    return InterceptorsWrapper(
      onError: (error, handler) {
        _handleNetworkError(error);

        // Log security events for certain errors
        if (error.response?.statusCode == 401) {
          _securityService.logSecurityEvent('Unauthorized access attempt');
        } else if (error.response?.statusCode == 429) {
          _securityService.logSecurityEvent('Rate limit exceeded');
        }

        handler.next(error);
      },
    );
  }

  // Certificate pinning configuration
  void _configureCertificatePinning() {
    // Note: For production, implement proper certificate pinning
    // This is a placeholder implementation
    _dio.options.connectTimeout = _connectTimeout;
    _dio.options.receiveTimeout = _receiveTimeout;
    _dio.options.sendTimeout = _sendTimeout;
  }

  // Validate security headers in response
  void _validateSecurityHeaders(Response response) {
    final headers = response.headers;

    // Check for required security headers
    final requiredHeaders = [
      'strict-transport-security',
      'x-frame-options',
      'x-content-type-options',
    ];

    for (final header in requiredHeaders) {
      if (!headers.map.containsKey(header)) {
        _securityService.logAuditEvent(
          userId: 'system',
          action: 'Missing security header',
          resourceId: 'system',
          details: {
            'header': header,
            'url': response.requestOptions.uri.toString(),
          },
        );
      }
    }
  }

  // Handle network errors
  void _handleNetworkError(DioException error) {
    String message = 'Network error occurred';

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        message = 'Connection timeout';
        break;
      case DioExceptionType.sendTimeout:
        message = 'Send timeout';
        break;
      case DioExceptionType.receiveTimeout:
        message = 'Receive timeout';
        break;
      case DioExceptionType.badResponse:
        message = 'Server error: ${error.response?.statusCode}';
        break;
      case DioExceptionType.cancel:
        message = 'Request cancelled';
        break;
      case DioExceptionType.unknown:
        message = 'Unknown network error';
        break;
      default:
        message = 'Network error';
    }

    _logger.e('Network Error: $message', error: error);
  }

  // Generic HTTP methods with built-in security
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      _logger.e('GET request failed: $path', error: e);
      rethrow;
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      // Sanitize request data
      if (data is Map<String, dynamic>) {
        data = _sanitizeRequestData(data);
      }

      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      _logger.e('POST request failed: $path', error: e);
      rethrow;
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      if (data is Map<String, dynamic>) {
        data = _sanitizeRequestData(data);
      }

      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      _logger.e('PUT request failed: $path', error: e);
      rethrow;
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } catch (e) {
      _logger.e('DELETE request failed: $path', error: e);
      rethrow;
    }
  }

  // Sanitize request data
  Map<String, dynamic> _sanitizeRequestData(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    for (final entry in data.entries) {
      if (entry.value is String) {
        sanitized[entry.key] = _securityService.sanitizeInput(entry.value);
      } else {
        sanitized[entry.key] = entry.value;
      }
    }

    return sanitized;
  }

  // File upload with security checks
  Future<Response> uploadFile(
    String path,
    File file, {
    String fieldName = 'file',
    Map<String, dynamic>? data,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      // Validate file
      if (!await _validateFile(file)) {
        throw Exception('File validation failed');
      }

      final formData = FormData.fromMap({
        fieldName: await MultipartFile.fromFile(
          file.path,
          filename: file.path.split('/').last,
        ),
        ...?data,
      });

      return await _dio.post(
        path,
        data: formData,
        onSendProgress: onSendProgress,
      );
    } catch (e) {
      _logger.e('File upload failed: $path', error: e);
      rethrow;
    }
  }

  // File validation
  Future<bool> _validateFile(File file) async {
    try {
      // Check file size (max 10MB)
      final fileSize = await file.length();
      if (fileSize > 10 * 1024 * 1024) {
        _logger.w('File too large: ${fileSize}bytes');
        return false;
      }

      // Check file extension
      final allowedExtensions = [
        '.jpg',
        '.jpeg',
        '.png',
        '.pdf',
        '.doc',
        '.docx'
      ];
      final extension = file.path.toLowerCase().split('.').last;
      if (!allowedExtensions.contains('.$extension')) {
        _logger.w('File type not allowed: $extension');
        return false;
      }

      return true;
    } catch (e) {
      _logger.e('File validation error', error: e);
      return false;
    }
  }

  // Clean up resources
  void dispose() {
    _dio.close();
  }

  // Reset service for reuse
  Future<void> reset() async {
    dispose();
    _logger.i('Network service reset');
  }
}
