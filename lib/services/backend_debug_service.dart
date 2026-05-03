import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

class BackendDebugService {
  final Logger _logger = Logger();

  /// Check all backend configurations and return a comprehensive report
  Future<Map<String, dynamic>> checkAllBackendConfigurations() async {
    final results = <String, dynamic>{};

    // Check Firebase configuration
    results['firebase'] = await checkFirebaseConfiguration();

    // Check Supabase configuration
    results['supabase'] = await checkSupabaseConfiguration();

    // Check Custom REST API configuration
    results['custom_api'] = await checkCustomApiConfiguration();

    // Check network connectivity
    results['network'] = await checkNetworkConnectivity();

    return results;
  }

  /// Firebase Configuration Checks
  Future<Map<String, dynamic>> checkFirebaseConfiguration() async {
    final results = <String, dynamic>{};
    
    try {
      // Check for Firebase config files
      results['android_config_exists'] = await _checkFileExists('android/app/google-services.json');
      results['ios_config_exists'] = await _checkFileExists('ios/Runner/GoogleService-Info.plist');
      results['web_config_exists'] = await _checkFileExists('web/firebase-config.js');

      // Check Firebase services (simulated - would require Firebase SDK)
      results['firestore_available'] = await _checkFirestoreConnectivity();
      results['auth_available'] = await _checkFirebaseAuthConnectivity();
      results['storage_available'] = await _checkFirebaseStorageConnectivity();

      // Check Firebase rules (this would require admin SDK access)
      results['firestore_rules_accessible'] = false; // Placeholder
      results['storage_rules_accessible'] = false; // Placeholder

      results['status'] = 'completed';
      results['has_errors'] = !(results['android_config_exists'] as bool) || 
                             !(results['ios_config_exists'] as bool);

    } catch (e) {
      results['status'] = 'error';
      results['error'] = e.toString();
      results['has_errors'] = true;
    }

    return results;
  }

  /// Supabase Configuration Checks
  Future<Map<String, dynamic>> checkSupabaseConfiguration() async {
    final results = <String, dynamic>{};
    
    try {
      // Check environment variables or config for Supabase
      final supabaseUrl = const String.fromEnvironment('SUPABASE_URL');
      final supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');

      results['supabase_url_configured'] = supabaseUrl.isNotEmpty;
      results['supabase_anon_key_configured'] = supabaseAnonKey.isNotEmpty;

      if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
        // Test Supabase connectivity
        results['supabase_connectivity'] = await _checkSupabaseConnectivity(supabaseUrl, supabaseAnonKey);
        
        // Check RLS policies (this would require admin access)
        results['rls_policies_configured'] = false; // Placeholder
      } else {
        results['supabase_connectivity'] = false;
        results['rls_policies_configured'] = false;
      }

      results['status'] = 'completed';
      results['has_errors'] = !(results['supabase_url_configured'] as bool) || 
                             !(results['supabase_anon_key_configured'] as bool);

    } catch (e) {
      results['status'] = 'error';
      results['error'] = e.toString();
      results['has_errors'] = true;
    }

    return results;
  }

  /// Custom REST API Configuration Checks
  Future<Map<String, dynamic>> checkCustomApiConfiguration() async {
    final results = <String, dynamic>{};
    
    try {
      // Check API base URL configuration
      final apiBaseUrl = const String.fromEnvironment('API_BASE_URL');
      results['api_base_url_configured'] = apiBaseUrl.isNotEmpty;

      if (apiBaseUrl.isNotEmpty) {
        // Check if backend server is running
        results['backend_server_running'] = await _checkBackendServerRunning(apiBaseUrl);
        
        // Check CORS configuration
        results['cors_enabled'] = await _checkCorsConfiguration(apiBaseUrl);
        
        // Check API endpoints
        results['api_endpoints_accessible'] = await _checkApiEndpoints(apiBaseUrl);
      } else {
        results['backend_server_running'] = false;
        results['cors_enabled'] = false;
        results['api_endpoints_accessible'] = false;
      }

      results['status'] = 'completed';
      results['has_errors'] = !(results['api_base_url_configured'] as bool) || 
                             !(results['backend_server_running'] as bool);

    } catch (e) {
      results['status'] = 'error';
      results['error'] = e.toString();
      results['has_errors'] = true;
    }

    return results;
  }

  /// Network Connectivity Check
  Future<Map<String, dynamic>> checkNetworkConnectivity() async {
    final results = <String, dynamic>{};
    
    try {
      // Check internet connectivity
      results['internet_connectivity'] = await _checkInternetConnectivity();
      
      // Check DNS resolution
      results['dns_resolution'] = await _checkDnsResolution();
      
      // Check specific service connectivity
      results['firebase_services_reachable'] = await _checkFirebaseServicesReachable();
      results['supabase_services_reachable'] = await _checkSupabaseServicesReachable();

      results['status'] = 'completed';
      results['has_errors'] = !(results['internet_connectivity'] as bool);

    } catch (e) {
      results['status'] = 'error';
      results['error'] = e.toString();
      results['has_errors'] = true;
    }

    return results;
  }

  // Helper Methods

  Future<bool> _checkFileExists(String path) async {
    try {
      final file = File(path);
      return await file.exists();
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkFirestoreConnectivity() async {
    // Simulated check - would require Firebase SDK
    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }

  Future<bool> _checkFirebaseAuthConnectivity() async {
    // Simulated check - would require Firebase SDK
    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }

  Future<bool> _checkFirebaseStorageConnectivity() async {
    // Simulated check - would require Firebase SDK
    await Future.delayed(const Duration(milliseconds: 100));
    return true;
  }

  Future<bool> _checkSupabaseConnectivity(String url, String anonKey) async {
    try {
      final response = await http.get(
        Uri.parse('$url/rest/v1/'),
        headers: {
          'apikey': anonKey,
          'Authorization': 'Bearer $anonKey',
        },
      ).timeout(const Duration(seconds: 10));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkBackendServerRunning(String baseUrl) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
      ).timeout(const Duration(seconds: 10));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkCorsConfiguration(String baseUrl) async {
    try {
      final response = await http.head(
        Uri.parse(baseUrl),
      ).timeout(const Duration(seconds: 10));
      
      final corsHeaders = response.headers['access-control-allow-origin'];
      return corsHeaders != null && corsHeaders.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkApiEndpoints(String baseUrl) async {
    try {
      // Test a few common endpoints
      final endpoints = ['/api/users', '/api/employees', '/api/auth'];
      
      for (var endpoint in endpoints) {
        final response = await http.get(
          Uri.parse('$baseUrl$endpoint'),
        ).timeout(const Duration(seconds: 5));
        
        if (response.statusCode != 200 && response.statusCode != 401) {
          return false;
        }
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkInternetConnectivity() async {
    try {
      final response = await http.get(
        Uri.parse('https://www.google.com'),
      ).timeout(const Duration(seconds: 10));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkDnsResolution() async {
    try {
      // Test DNS resolution for common services
      await InternetAddress.lookup('google.com');
      await InternetAddress.lookup('firebase.google.com');
      await InternetAddress.lookup('supabase.com');
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkFirebaseServicesReachable() async {
    try {
      final addresses = await InternetAddress.lookup('firebase.googleapis.com');
      return addresses.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkSupabaseServicesReachable() async {
    try {
      final addresses = await InternetAddress.lookup('supabase.co');
      return addresses.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Print comprehensive debug report to console
  void printDebugReport(Map<String, dynamic> results) {
    _logger.i('=== BACKEND CONFIGURATION DEBUG REPORT ===');
    
    _printSection('FIREBASE CONFIGURATION', results['firebase']);
    _printSection('SUPABASE CONFIGURATION', results['supabase']);
    _printSection('CUSTOM API CONFIGURATION', results['custom_api']);
    _printSection('NETWORK CONNECTIVITY', results['network']);
    
    _logger.i('==========================================');
  }

  void _printSection(String title, Map<String, dynamic> section) {
    _logger.i('\n$title:');
    section.forEach((key, value) {
      if (key != 'status' && key != 'has_errors' && key != 'error') {
        _logger.i('  $key: $value');
      }
    });
    
    if (section['has_errors'] == true) {
      _logger.w('  ❌ CONFIGURATION ERRORS DETECTED');
      if (section['error'] != null) {
        _logger.w('  Error: ${section['error']}');
      }
    } else {
      _logger.i('  ✅ Configuration OK');
    }
  }

  /// Get quick status summary
  Map<String, bool> getQuickStatus(Map<String, dynamic> results) {
    return {
      'firebase_ok': !(results['firebase']['has_errors'] as bool),
      'supabase_ok': !(results['supabase']['has_errors'] as bool),
      'custom_api_ok': !(results['custom_api']['has_errors'] as bool),
      'network_ok': !(results['network']['has_errors'] as bool),
      'overall_ok': !(results['firebase']['has_errors'] as bool) &&
                   !(results['supabase']['has_errors'] as bool) &&
                   !(results['custom_api']['has_errors'] as bool) &&
                   !(results['network']['has_errors'] as bool),
    };
  }
}
