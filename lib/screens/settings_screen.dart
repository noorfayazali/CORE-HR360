// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/screens/auth/login_screen.dart';
import 'package:hr360/screens/admin/leave_settings_screen.dart';
import 'package:hr360/providers/settings_provider.dart';
import 'package:hr360/models/user.dart';
import 'package:hr360/routes/app_routes.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final currentUser = context.watch<AuthService>().currentUser;
    final role = currentUser?.role;

    return Scaffold(
      appBar: AppBar(
        title: Text('${role?.name.toUpperCase() ?? ''} Settings'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: ListView(
        children: [
          _buildSectionHeader('Account Settings'),
          _buildListTile(
            'Profile',
            Icons.person_outline,
            () => Navigator.of(context).pushNamed('/profile'),
          ),
          _buildListTile(
            'Security',
            Icons.security,
            () => _showSecuritySettings(),
          ),
          _buildListTile(
            'Privacy',
            Icons.privacy_tip,
            () => _showPrivacySettings(),
          ),
          _buildListTile(
            'Submit Resignation',
            Icons.exit_to_app,
            () => Navigator.of(context).pushNamed(AppRoutes.resignation),
          ),

          const Divider(),

          // Admin specific settings
          if (role == UserRole.admin) ...[
            _buildSectionHeader('Admin Settings'),
            _buildListTile(
              'Leave Policies',
              Icons.policy,
              () => Navigator.of(context).push(MaterialPageRoute(builder: (c) => const LeaveSettingsScreen())),
            ),
            _buildListTile(
              'System Config',
              Icons.settings_applications,
              () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System config coming soon'))),
            ),
            const Divider(),
          ],

          // HR specific settings
          if (role == UserRole.hr) ...[
            _buildSectionHeader('HR Settings'),
            _buildListTile(
              'Leave Policies Configuration',
              Icons.policy,
              () => Navigator.of(context).push(MaterialPageRoute(builder: (c) => const LeaveSettingsScreen())),
            ),
            const Divider(),
          ],
          
          // Manager specific settings
          if (role == UserRole.manager) ...[
            _buildSectionHeader('Team Manager Settings'),
            _buildListTile(
              'Team Preferences',
              Icons.group_work,
              () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Team Preferences coming soon'))),
            ),
            const Divider(),
          ],

          // Employee specific settings
          if (role == UserRole.employee) ...[
            _buildSectionHeader('Employee Settings'),
            _buildListTile(
              'Work Preferences',
              Icons.work_outline,
              () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Work Preferences coming soon'))),
            ),
            const Divider(),
          ],

          _buildSectionHeader('App Settings'),
          _buildSwitchTile(
            'Notifications',
            Icons.notifications_outlined,
            settings.notificationsEnabled,
            (value) => settings.toggleNotifications(value),
          ),
          _buildSwitchTile(
            'Dark Mode',
            Icons.dark_mode,
            settings.isDarkMode,
            (value) => settings.toggleDarkMode(value),
          ),
          _buildSwitchTile(
            'Biometric Authentication',
            Icons.fingerprint,
            settings.useBiometrics,
            (value) async {
               final success = await context.read<SettingsProvider>().toggleBiometrics(value);
               if (!success && value && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to enable biometric authentication.')));
               }
            },
          ),
          _buildListTile(
            'Language',
            Icons.language,
            () => _showLanguageDialog(settings),
          ),

          const Divider(),

          _buildSectionHeader('Support'),
          _buildListTile(
            'Help & Support',
            Icons.help_outline,
            () => Navigator.of(context).pushNamed('/help-support'),
          ),
          _buildListTile(
            'About',
            Icons.info_outline,
            () => _showAboutDialog(),
          ),
          _buildListTile(
            'Version',
            Icons.system_update,
            () => _showVersionInfo(),
            subtitle: '1.0.0',
          ),

          
          const SizedBox(height: 24),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ElevatedButton.icon(
              onPressed: () => _handleLogout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Log Out'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                foregroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildListTile(String title, IconData icon, VoidCallback onTap, {String? subtitle}) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile(String title, IconData icon, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }

  void _showSecuritySettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Security Settings'),
        content: const Text('Security settings will be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPrivacySettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Settings'),
        content: const Text('Privacy settings will be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(SettingsProvider settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('English'),
              value: 'English',
              groupValue: settings.language,
              onChanged: (value) {
                 settings.setLanguage(value!);
                 Navigator.of(context).pop();
              },
            ),
            RadioListTile<String>(
              title: const Text('Spanish'),
              value: 'Spanish',
              groupValue: settings.language,
              onChanged: (value) {
                 settings.setLanguage(value!);
                 Navigator.of(context).pop();
              },
            ),
            RadioListTile<String>(
              title: const Text('French'),
              value: 'French',
              groupValue: settings.language,
              onChanged: (value) {
                 settings.setLanguage(value!);
                 Navigator.of(context).pop();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'HR360',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2024 HR360. All rights reserved.',
    );
  }

  void _showVersionInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Version Information'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: 1.0.0'),
            SizedBox(height: 8),
            Text('Build: 2024.01.01'),
            SizedBox(height: 8),
            Text('Platform: Flutter'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.logout();
      
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }
}
