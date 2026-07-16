import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/language_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/medicine/presentation/screens/add_medicine_screen.dart';
import '../../features/medicine/presentation/screens/dashboard_screen.dart';
import '../../features/reports/presentation/screens/mmas8_screen.dart';
import '../../features/onboarding/presentation/screens/profile_completion_screen.dart';
import '../../features/chat/presentation/screens/chat_screen.dart';
import '../../features/caregiver/presentation/screens/caregiver_screen.dart';
import '../../features/doctor/presentation/screens/doctor_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';

// GoRouter provider that listens to auth status for reactive navigation redirects
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/language',
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/add-medicine',
        builder: (context, state) => const AddMedicineScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/mmas8',
        builder: (context, state) => const Mmas8Screen(),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (context, state) => const ProfileCompletionScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ChatScreen(),
      ),
      GoRoute(
        path: '/caregiver',
        builder: (context, state) => const CaregiverScreen(),
      ),
      GoRoute(
        path: '/doctor',
        builder: (context, state) => const DoctorScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
    ],
    redirect: (context, state) {
      // Get Hive settings box for checking state
      final box = Hive.box('settings');
      final hasSelectedLanguage = box.get('language_selected', defaultValue: false);
      final isOnboardingCompleted = box.get('onboarding_completed', defaultValue: false);

      final userAsync = authState;
      
      // If we are still resolving authentication status, do not redirect
      if (userAsync.isLoading || userAsync.hasError) {
        return null;
      }

      final isLoggedIn = userAsync.value != null;
      final isGoingToSplash = state.matchedLocation == '/';
      final isGoingToAuth = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup' ||
          state.matchedLocation == '/welcome';

      // 1. Language Selection Check
      if (!hasSelectedLanguage && state.matchedLocation != '/language') {
        return '/language';
      }

      // 2. Auth State Redirects
      if (isLoggedIn) {
        // If logged in but navigating to auth pages, redirect to Home or Onboarding
        if (isGoingToSplash || isGoingToAuth) {
          return isOnboardingCompleted ? '/home' : '/onboarding';
        }
      } else {
        // If not logged in and trying to go to protected pages, redirect to Welcome
        if (!isGoingToSplash && !isGoingToAuth && state.matchedLocation != '/language') {
          return '/welcome';
        }
      }

      return null;
    },
  );
});
