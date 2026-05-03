import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:hr360/routes/route_generator.dart';
import 'package:hr360/routes/app_routes.dart';
import 'package:hr360/routes/route_guards.dart';
import 'package:hr360/services/service_initializer.dart';
import 'package:hr360/services/auth_service.dart';
import 'package:hr360/services/notifications_service.dart';
import 'package:hr360/services/navigation_service.dart';
import 'package:hr360/services/database_initialization_service.dart';
import 'package:hr360/services/adaptive_learning_service.dart';
import 'package:flutter/services.dart';
import 'package:hr360/utils/logger.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hr360/firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hr360/data/sync/background_sync.dart'; // Add this import
import 'package:hr360/services/ai_recruitment_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hr360/services/push_notification_service.dart';
import 'package:hr360/providers/settings_provider.dart';
class AppLifecycleObserver with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        Logger.info(
            'App lifecycle state changed to: $state - performing cleanup');
        _performCleanup();
        break;
      case AppLifecycleState.resumed:
        Logger.info('App resumed');
        break;
      case AppLifecycleState.hidden:
        Logger.info('App hidden');
        break;
    }
  }

  void _performCleanup() async {
    try {
      // Close any open database connections
      // This helps prevent database locks on subsequent runs
      Logger.info('Performing app cleanup - closing database...');
      await DatabaseInitializationService().close();
      Logger.info('App cleanup completed successfully');
    } catch (e) {
      Logger.error('Error during app cleanup', e);
    }
  }
}

void main() async {
  // Ensure Flutter binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Environment Variables
  await dotenv.load(fileName: '.env');

  // Register app lifecycle observer for proper database cleanup
  final appLifecycleObserver = AppLifecycleObserver();

  // Initialize Supabase (Commented out for Firebase)
  /*
  try {
    await SupabaseService.initialize(
      url: dotenv.env['SUPABASE_URL'] ?? '',
      anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
    );
  } catch (e) {
    Logger.error('Failed to initialize Supabase', e);
  }
  */

  // Initialize Firebase (Safely)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    Logger.info('Firebase Initialized Successfully');
    
    // Register background handler before runApp
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    
    await PushNotificationService.initialize();
    
  } catch (e) {
    Logger.error('Failed to initialize Firebase', e);
  }

  // Start the Workmanager
  try {
    initializeBackgroundSync();
    Logger.info('Background Sync Initialized');
  } catch (e) {
    Logger.error('Failed to initialize background sync', e);
  }

  // Set up global error handling
  FlutterError.onError = (FlutterErrorDetails details) {
    Logger.error('Flutter Error', details.exception, details.stack);
  };
  WidgetsBinding.instance.addObserver(appLifecycleObserver);

  // Ensure portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const AppInitializer());
}

class HR360App extends StatelessWidget {
  final DatabaseInitializationService databaseService;
  final AuthService authService;

  const HR360App({
    super.key,
    required this.databaseService,
    required this.authService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider(create: (_) => NotificationsService()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        Provider(create: (_) => NavigationService.instance),
        Provider.value(value: databaseService),
        ChangeNotifierProvider(create: (_) => AIRecruitmentService()),
        Provider<AdaptiveLearningService>(create: (_) => AdaptiveLearningService()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'HR360',
            debugShowCheckedModeBanner: false,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              primarySwatch: Colors.blue,
              fontFamily: 'Inter',
              useMaterial3: true,
              brightness: Brightness.light,
            ),
            darkTheme: ThemeData(
              primarySwatch: Colors.blue,
              fontFamily: 'Inter',
              useMaterial3: true,
              brightness: Brightness.dark,
            ),
            navigatorKey: navigatorKey,
            initialRoute: AppRoutes.authWrapper,
            onGenerateRoute: RouteGenerator.generateRoute,
          );
        },
      ),
    );
  }
}

// Enhanced error handling widget
class ErrorApp extends StatelessWidget {
  final String error;
  final String stackTrace;

  const ErrorApp({super.key, required this.error, required this.stackTrace});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    size: 64, color: Color.fromARGB(255, 145, 69, 64)),
                const SizedBox(height: 16),
                const Text(
                  'Initialization Error',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red, fontSize: 16),
                ),
                const SizedBox(height: 16),
                ExpansionTile(
                  title: const Text('Technical Details'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        stackTrace,
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    // Restart the app
                    main();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// App initializer with loading screen
class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  late Future<Map<String, dynamic>> _initializationFuture;
  String _statusMessage = 'Starting initialization...';

  @override
  void initState() {
    super.initState();
    _initializationFuture = _initializeApp();
  }

  void _updateStatus(String message) {
    if (mounted) {
      setState(() {
        _statusMessage = message;
      });
    }
    Logger.info(message);
  }

  Future<Map<String, dynamic>> _initializeApp() async {
    try {
      _updateStatus('Initializing services...');

      // Initialize all services with proper error handling using ServiceInitializer
      // Initialize all services with proper error handling using ServiceInitializer


      // We need to initialize components sequentially to track progress
      // Using ServiceInitializer directly logic here for better visibility
      
      // Database initialization (now supported on Web too)
      _updateStatus('Step 1/4: Initializing Local Database (10s timeout)...');
      Logger.info('DEBUG: Calling DatabaseInitializationService().initializeAll()');
      try {
        await DatabaseInitializationService().initializeAll().timeout(const Duration(seconds: 10), onTimeout: () {
            throw TimeoutException('Database initialization timed out after 10 seconds');
        });
        Logger.info('DEBUG: DatabaseInitializationService().initializeAll() completed');
      } catch (e) {
            Logger.error('Database Init Failed', e);
            // Rethrow if crucial, or handle gracefully
            rethrow;
      }

      _updateStatus('Step 2/4: Initializing Auth...');
      final authService = AuthService();
      _updateStatus('Step 2/4: Init Auth with DB...');
      await authService.initializeWithDatabase(DatabaseInitializationService().sqlite);

      _updateStatus('Step 3/4: Initializing Business Logic...');
      // Initialize other services (simplified for now to avoid ServiceInitializer opacity)
       await ServiceInitializer().initializeAllServices();

      _updateStatus('Step 4/4: Finalizing...');
      
      final databaseService = DatabaseInitializationService();

      return {
        'databaseService': databaseService,
        'authService': authService,
      };
    } catch (e, stackTrace) {
      Logger.error('Initialization failed', e, stackTrace);
      if (!kIsWeb) {
        throw Exception('Initialization failed at "$_statusMessage": $e');
      } else {
         return {
          'databaseService': DatabaseInitializationService(),
          'authService': AuthService(),
        };
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _initializationFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return LoadingApp(status: _statusMessage);
        } else if (snapshot.hasError) {
          return ErrorApp(
            error: snapshot.error.toString(),
            stackTrace: snapshot.stackTrace.toString(),
          );
        } else {
          final services = snapshot.data!;
          return HR360App(
            databaseService: services['databaseService'] as DatabaseInitializationService,
            authService: services['authService'] as AuthService,
          );
        }
      },
    );
  }
}

// Loading screen widget
class LoadingApp extends StatelessWidget {
  final String status;
  
  const LoadingApp({super.key, this.status = 'Initializing...'});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.blue, Colors.blueAccent],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                const Icon(
                  Icons.business_center,
                  size: 80,
                  color: Colors.white,
                ),
                const SizedBox(height: 24),
                // App name
                const Text(
                  'HR360',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Complete HR Management Solution',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 48),
                // Loading indicator
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                const SizedBox(height: 24),
                Text(
                  status,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

