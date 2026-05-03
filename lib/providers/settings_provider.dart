import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';

class SettingsProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool _useBiometrics = false;
  bool _notificationsEnabled = true;
  String _language = 'English';

  bool get isDarkMode => _isDarkMode;
  bool get useBiometrics => _useBiometrics;
  bool get notificationsEnabled => _notificationsEnabled;
  String get language => _language;

  final LocalAuthentication _localAuth = LocalAuthentication();

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    _useBiometrics = prefs.getBool('useBiometrics') ?? false;
    _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
    _language = prefs.getString('language') ?? 'English';
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool value) async {
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    notifyListeners();
  }

  Future<bool> toggleBiometrics(bool value) async {
    if (value) {
      try {
        if (kIsWeb) {
            // Web doesn't natively support local_auth biometrics reliably in all browsers. 
            // We simulate success or show fallback UI if this was a real production app.
            // For now, simply allow it or return false since web often uses password managers.
        } else {
            final canCheck = await _localAuth.canCheckBiometrics;
            final isDeviceSupported = await _localAuth.isDeviceSupported();
            
            if (!canCheck || !isDeviceSupported) {
               // Fallback to PIN if biometrics are not available
               debugPrint('Biometrics not available. Falling back to PIN/Password mechanism.');
               // In a real app we might prompt for PIN here to enable it.
               // We will allow enabling the flag so that the lock screen can fallback to PIN.
            } else {
               final didAuthenticate = await _localAuth.authenticate(
                 localizedReason: 'Please authenticate to enable biometric or PIN login',
                 options: const AuthenticationOptions(
                    biometricOnly: false, // Changed to false to allow PIN fallback
                    stickyAuth: true,
                 ),
               );
               
               if (!didAuthenticate) return false;
            }
        }
      } catch (e) {
        debugPrint('Error enabling biometrics: $e');
        return false;
      }
    }
    
    _useBiometrics = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useBiometrics', value);
    notifyListeners();
    return true;
  }

  Future<void> toggleNotifications(bool value) async {
    _notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    _language = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', value);
    notifyListeners();
  }
}
