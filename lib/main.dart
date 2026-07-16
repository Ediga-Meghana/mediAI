import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/theme.dart';
import 'core/router/router.dart';

void main() async {
  // Ensure Flutter engine bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize local database (Hive)
  await Hive.initFlutter();
  
  // Open local storage boxes
  await Hive.openBox('settings');
  await Hive.openBox('patient_profile');
  await Hive.openBox('medicines');
  await Hive.openBox('medicine_reminders');
  await Hive.openBox('mmas8_records');
  await Hive.openBox('chat_history');

  // Safely attempt to initialize Firebase services.
  // If configuration files (google-services.json / GoogleService-Info.plist) are missing,
  // the app catches the error and runs in local Sandboxed Mock Mode automatically.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    // Safe fallback: Firebase not configured or running in sandboxed environment.
    // The AuthRepository will automatically handle mock operations.
  }
  
  runApp(
    const ProviderScope(
      child: MediAIApp(),
    ),
  );
}

class MediAIApp extends ConsumerWidget {
  const MediAIApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MediAI',
      debugShowCheckedModeBanner: false,
      
      // Theme configurations (Material 3 premium themes)
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Follows device dark/light theme setting
      
      // GoRouter Configuration
      routerConfig: router,
    );
  }
}
