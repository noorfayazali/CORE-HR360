import 'package:workmanager/workmanager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'sync_engine.dart';
import '../../firebase_options.dart';
import '../../utils/logger.dart';

import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Must initialize Firebase inside the background isolate!
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ); 
      
      final SyncEngine engine = SyncEngine();
      await engine.syncAll();
      return Future.value(true);
    } catch (e) {
      // Return false to let WorkManager know it failed, it will retry based on config
      Logger.error('Background tasks error', e);
      return Future.value(false); 
    }
  });
}

void initializeBackgroundSync() {
  if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
    Logger.info('Background sync is not supported on this platform. Skipping Workmanager initialization.');
    return;
  }

  try {
    Workmanager().initialize(
      callbackDispatcher,
    );

    // Periodic Sync every 15 minutes (Android Workmanager minimum is 15min)
    Workmanager().registerPeriodicTask(
      'periodic-sync-hr360',
      'syncDataTask',
      frequency: const Duration(minutes: 15), 
      constraints: Constraints(
        networkType: NetworkType.connected, 
        requiresBatteryNotLow: true,
      ),
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 10),
    );
  } catch (e) {
    Logger.error('Error initializing background sync', e);
  }
}
