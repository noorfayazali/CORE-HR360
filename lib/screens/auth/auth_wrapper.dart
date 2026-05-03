import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/navigation_service.dart';
import 'package:hr360/routes/app_routes.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late Future<bool> _authFuture;

  @override
  void initState() {
    super.initState();

    // Call checkAuthStatus once and store the future.
    // We use listen: false to avoid loops if checkAuthStatus notifies listeners.
    final authService = Provider.of<AuthService>(context, listen: false);
    _authFuture = authService.checkAuthStatus().timeout(
      const Duration(seconds: 5),
      onTimeout: () {

        return false;
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    return FutureBuilder<bool>(
      future: _authFuture,
      builder: (context, snapshot) {
        // print('DEBUG: AuthWrapper snapshot: ${snapshot.connectionState}, hasData: ${snapshot.hasData}, hasError: ${snapshot.hasError}');

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {

          WidgetsBinding.instance.addPostFrameCallback((_) {
             NavigationService.instance.navigateTo(AppRoutes.moduleSelection, clearStack: true);
          });
          return const SizedBox.shrink();
        }

        if (snapshot.hasData && snapshot.data == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {

            NavigationService.instance.navigateTo(AppRoutes.moduleSelection, clearStack: true);
          });
          return const SizedBox.shrink();
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {

            NavigationService.instance.navigateTo(AppRoutes.moduleSelection, clearStack: true);
          });
          return const SizedBox.shrink(); 
        }
      },
    );
  }
}
