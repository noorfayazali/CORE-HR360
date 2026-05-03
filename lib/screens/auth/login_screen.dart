import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/navigation_service.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/providers/settings_provider.dart';
import 'package:local_auth/local_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _targetModule = 'enterprise'; // default to enterprise

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    debugPrint('LoginScreen: didChangeDependencies args: $args (${args.runtimeType})');
    
    if (args != null && args is Map) {
      if (args.containsKey('targetModule')) {
        setState(() {
          _targetModule = args['targetModule'].toString();
          debugPrint('LoginScreen: Set target module to $_targetModule');
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final success = await authService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      setState(() => _isLoading = false);

      if (success != null && mounted) {
           final user = authService.currentUser;
           if (user?.mustChangePassword == true) {
             NavigationService.instance.navigateTo(AppRoutes.changePassword, clearStack: true);
           } else if (_targetModule == 'college') {
             NavigationService.instance.navigateTo(AppRoutes.collegeDashboard, clearStack: true);
           } else {
             NavigationService.instance.navigateTo(AppRoutes.main, clearStack: true);
           }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleBiometricLogin() async {
    setState(() => _isLoading = true);
    
    try {
       final localAuth = LocalAuthentication();
       final canCheck = await localAuth.canCheckBiometrics;
       final isDeviceSupported = await localAuth.isDeviceSupported();
       
       if (!canCheck || !isDeviceSupported) {
          throw Exception('Device does not support biometrics or PIN.');
       }
       
       final didAuthenticate = await localAuth.authenticate(
          localizedReason: 'Please authenticate to log in',
          options: const AuthenticationOptions(
             biometricOnly: false,
             stickyAuth: true,
          ),
       );
       
       if (didAuthenticate) {
          // If biometric succeeds, we bypass manual email/password
          // In a real app, you'd load a secure token or encrypt credentials.
          // For now, if the user enabled biometrics, we bypass this demo login securely.
          final authService = Provider.of<AuthService>(context, listen: false);
          // Assuming user was previously logged in, we perform an auto-login
          final success = await authService.autoLogin();
          
          if (success != null && mounted) {
               final user = authService.currentUser;
               if (user?.mustChangePassword == true) {
                 NavigationService.instance.navigateTo(AppRoutes.changePassword, clearStack: true);
               } else if (_targetModule == 'college') {
                 NavigationService.instance.navigateTo(AppRoutes.collegeDashboard, clearStack: true);
               } else {
                 NavigationService.instance.navigateTo(AppRoutes.main, clearStack: true);
               }
          } else {
               throw Exception('Could not recover session. Please log in manually.');
          }
       }
    } catch (e) {
       if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
             content: Text(e.toString().replaceFirst('Exception: ', '')),
             backgroundColor: Colors.red,
           ),
         );
       }
    } finally {
       if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCollege = _targetModule == 'college';
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isCollege 
              ? [Colors.indigo.shade900, const Color(0xFF4338CA), const Color(0xFF6366F1)]
              : [Colors.blue.shade900, const Color(0xFF1E3A8A), const Color(0xFF3B82F6)],
          ),
        ),
        child: SafeArea(
          child: Center( // Center vertically
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card( // Add a card for contrast
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                color: Colors.white.withValues(alpha: 0.95),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min, // shrink wrap
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Animated Logo
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.elasticOut,
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Opacity(
                              opacity: value.clamp(0.0, 1.0),
                              child: child,
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: isCollege ? Colors.indigo : Theme.of(context).primaryColor,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isCollege ? Colors.indigo : Colors.blue).withValues(alpha: 0.4),
                                    blurRadius: 15,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                isCollege ? Icons.school : Icons.business_center,
                                size: 50,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              isCollege ? 'College Placement' : 'HR360',
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isCollege ? Colors.indigo : Theme.of(context).primaryColor,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isCollege ? 'Student & Placement Portal' : 'Complete HR Management Solution',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 60),
              // Login Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!value.contains('@') || !value.contains('.')) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleLogin(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isCollege ? Colors.indigo : Colors.blue,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Login', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    Consumer<SettingsProvider>(
                       builder: (context, settings, child) {
                          if (!settings.useBiometrics) return const SizedBox.shrink();
                          return Padding(
                             padding: const EdgeInsets.only(top: 16),
                             child: SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: OutlinedButton.icon(
                                  onPressed: _isLoading ? null : _handleBiometricLogin,
                                  icon: const Icon(Icons.fingerprint),
                                  label: const Text('Login with Biometrics / PIN'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: isCollege ? Colors.indigo : Colors.blue,
                                    side: BorderSide(color: isCollege ? Colors.indigo : Colors.blue),
                                  ),
                                ),
                             ),
                          );
                       },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Registration Link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text(
                    "Don't have an account? ",
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  TextButton(
                    onPressed: () {
                      NavigationService.instance.navigateTo(
                        AppRoutes.register,
                        arguments: {'targetModule': _targetModule},
                      );
                    },
                    child: Text('Sign Up', style: TextStyle(color: isCollege ? Colors.indigo : Colors.blue)),
                  ),
                ],
              ),
                  const SizedBox(height: 24),
                  // Demo Credentials
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);
  }
}
