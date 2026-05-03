# Backend Debug Service Guide

## Overview

The `BackendDebugService` provides comprehensive debugging and configuration checks for Firebase, Supabase, and Custom REST API backends. This service helps identify common configuration issues and connectivity problems.

## Features

- ✅ **Firebase Configuration Checks**
  - Config file existence (google-services.json, GoogleService-Info.plist)
  - Service connectivity (Firestore, Auth, Storageq)
  - Rules accessibility (placeholder - requires admin SDK)

- ✅ **Supabase Configuration Checks**
  - Environment variable validation (SUPABASE_URL, SUPABASE_ANON_KEY)
  - API connectivity testing
  - RLS policy checking (placeholder - requires admin access)

- ✅ **Custom REST API Checks**
  - API base URL configuration
  - Backend server status
  - CORS configuration
  - Endpoint accessibility

- ✅ **Network Connectivity Checks**
  - Internet connectivity
  - DNS resolution
  - Service-specific reachability

## Installation

The service is automatically available when you import it:

```dart
import 'package:hr360/services/backend_debug_service.dart';
```

## Usage Examples

### Basic Usage

```dart
final debugService = BackendDebugService();

// Run all checks
final results = await debugService.checkAllBackendConfigurations();

// Print comprehensive report
debugService.printDebugReport(results);

// Get quick status
final status = debugService.getQuickStatus(results);
```

### Specific Backend Checks

```dart
// Check only Firebase
final firebaseResults = await debugService.checkFirebaseConfiguration();

// Check only Supabase  
final supabaseResults = await debugService.checkSupabaseConfiguration();

// Check only Custom API
final apiResults = await debugService.checkCustomApiConfiguration();

// Check network
final networkResults = await debugService.checkNetworkConnectivity();
```

### Integration with App Initialization

```dart
// In your app initialization
Future<void> initializeApp() async {
  final debugService = BackendDebugService();
  
  try {
    final results = await debugService.checkAllBackendConfigurations();
    debugService.printDebugReport(results);
    
    final status = debugService.getQuickStatus(results);
    if (!status['overall_ok']!) {
      // Handle configuration errors
      print('Backend configuration issues detected');
    }
  } catch (e) {
    print('Error during backend debug: $e');
  }
}
```

## Configuration Requirements

### Firebase Setup

1. **Android**: Place `google-services.json` in `android/app/`
2. **iOS**: Place `GoogleService-Info.plist` in `ios/Runner/`
3. **Web**: Create `web/firebase-config.js`

### Supabase Setup

Set environment variables:
```bash
# In your environment or build configuration
SUPABASE_URL=your_supabase_url
SUPABASE_ANON_KEY=your_anon_key
```

### Custom REST API Setup

Set environment variable:
```bash
API_BASE_URL=your_api_base_url
```

## Expected Output

The service provides detailed console output:

```
=== BACKEND CONFIGURATION DEBUG REPORT ===

FIREBASE CONFIGURATION:
  android_config_exists: true
  ios_config_exists: false
  web_config_exists: false
  firestore_available: true
  auth_available: true
  storage_available: true
  ❌ CONFIGURATION ERRORS DETECTED

SUPABASE CONFIGURATION:
  supabase_url_configured: false
  supabase_anon_key_configured: false
  ✅ Configuration OK

=== QUICK STATUS SUMMARY ===
firebase_ok: ❌
supabase_ok: ✅
custom_api_ok: ✅
network_ok: ✅
overall_ok: ❌
```

## Troubleshooting Common Issues

### Firebase Issues
- **Missing config files**: Ensure files are in correct locations
- **Firebase rules**: Check Firestore and Storage rules in Firebase console
- **Service enablement**: Ensure required services are enabled in Firebase console

### Supabase Issues  
- **Environment variables**: Verify SUPABASE_URL and SUPABASE_ANON_KEY are set
- **RLS policies**: Check Row Level Security policies in Supabase dashboard
- **API connectivity**: Verify network connectivity to Supabase

### Custom API Issues
- **CORS**: Ensure backend has proper CORS headers
- **Server status**: Check if backend server is running
- **Endpoint accessibility**: Verify API endpoints are accessible

### Network Issues
- **Internet connectivity**: Check general internet access
- **DNS resolution**: Verify DNS can resolve service domains
- **Firewall**: Check for firewall blocking connections

## Advanced Usage

### Customizing Checks

You can extend the service to add custom checks:

```dart
class CustomBackendDebugService extends BackendDebugService {
  Future<bool> checkCustomDatabase() async {
    // Add your custom database checks here
    return true;
  }
}
```

### Integration with Logging

The service uses the `logger` package. You can customize logging:

```dart
final debugService = BackendDebugService();
// Custom logger configuration can be added here
```

## Testing

Run the example test:

```dart
import 'package:hr360/services/backend_debug_service_usage_example.dart';

void main() {
  testBackendDebugService();
}
```

## Best Practices

1. **Run during development**: Use during app development to catch configuration issues early
2. **Production monitoring**: Consider running checks periodically in production
3. **Error handling**: Always wrap debug calls in try-catch blocks
4. **User feedback**: Provide user-friendly messages for configuration errors
5. **Automated testing**: Integrate with your CI/CD pipeline

## Limitations

- Firebase rule checking requires admin SDK access (currently placeholder)
- Supabase RLS policy checking requires admin access (currently placeholder)  
- Some checks are simulated and may require actual backend implementations
- Network checks may be affected by local network configurations

## Support

For issues with the debug service, check:
- Console output for specific error messages
- Network connectivity
- Backend service status
- Configuration file locations and permissions
