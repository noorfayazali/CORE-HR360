
import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import 'package:uuid/uuid.dart';
import 'package:hr360/utils/logger.dart';

class SecurityService {
  // Singleton
  static final SecurityService _instance = SecurityService._internal();
  factory SecurityService() => _instance;
  SecurityService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  Future<void> initialize() async {
    // Initialization logic if needed (e.g. check platform)
  }

  // --- Secure Storage ---

  Future<String?> getSecureData(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e) {
      Logger.error('Failed to read secure data', e);
      return null;
    }
  }

  Future<void> storeSecureData(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      Logger.error('Failed to write secure data', e);
    }
  }

  // --- Device Info ---

  Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        return {
          'model': info.model,
          'device': info.device,
          'version': info.version.release,
          'id': info.id,
        };
      } else if (Platform.isIOS) {
        final info = await _deviceInfo.iosInfo;
        return {
          'model': info.model,
          'name': info.name,
          'systemName': info.systemName,
          'systemVersion': info.systemVersion,
          'identifier': info.identifierForVendor,
        };
      } else if (Platform.isWindows) {
         final info = await _deviceInfo.windowsInfo;
         return {
            'computerName': info.computerName,
            'numberOfCores': info.numberOfCores,
            'systemMemoryInMegabytes': info.systemMemoryInMegabytes,
         };
      }
      return {'platform': 'unknown'};
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  // --- Tokens & Logging ---

  String generateSecureToken() {
    return const Uuid().v4(); // Basic UUID token for now
  }

  Future<void> logSecurityEvent(String event, {Map<String, dynamic>? details, String? severity}) async {
    Logger.info('SECURITY EVENT: $event (Severity: $severity) - Details: $details');
    // In production, write to audit_logs table via DB Service or external system
  }

  Future<void> logAuditEvent({
    required String userId,
    required String action,
    required String resourceId,
    Map<String, dynamic>? details,
  }) async {
    Logger.info('AUDIT: User $userId performed $action on $resourceId. Details: $details');
     // In production, write to audit_logs table via DB Service
  }

  /// Sanitize input string to prevent injection or malicious content
  String sanitizeInput(String input) {
    // Basic sanitization: remove potential HTML tags or SQL injection patterns
    // In a real app, use a dedicated library.
    return input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  /// Validate email format
  bool isValidEmail(String email) {
    return RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+").hasMatch(email);
  }

  /// Validate phone format (Basic global format)
  bool isValidPhoneNumber(String phone) {
    return RegExp(r'^\+?[0-9]{10,15}$').hasMatch(phone);
  }

  /// Check password strength
  bool isStrongPassword(String password) {
    // Min 8 chars, 1 upper, 1 lower, 1 number, 1 special
    bool hasUppercase = password.contains(new RegExp(r'[A-Z]'));
    bool hasDigits = password.contains(new RegExp(r'[0-9]'));
    bool hasLowercase = password.contains(new RegExp(r'[a-z]'));
    bool hasSpecialCharacters = password.contains(new RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    
    return password.length >= 8 && hasUppercase && hasDigits && hasLowercase && hasSpecialCharacters;
  }

  /// Generate a SHA-256 hash for data integrity verification
  String generateRecordHash(Map<String, dynamic> data) {
    // Sort keys to ensure consistent order
    final sortedKeys = data.keys.toList()..sort();
    final buffer = StringBuffer();
    for (var key in sortedKeys) {
      if (key == 'hash' || key == 'updatedAt' || key == 'createdAt') continue; // Exclude time-bound fields if needed
      buffer.write('$key:${data[key]}|');
    }
    
    final bytes = utf8.encode(buffer.toString());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
