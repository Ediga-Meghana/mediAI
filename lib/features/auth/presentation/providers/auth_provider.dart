import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

// Providers the main Auth Repository instance, safely checking if Firebase is initialized
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  fb.FirebaseAuth? auth;
  try {
    if (Firebase.apps.isNotEmpty) {
      auth = fb.FirebaseAuth.instance;
    }
  } catch (_) {
    // Falls back to mock repository if Firebase is not initialized or fails
  }
  return AuthRepositoryImpl(firebaseAuth: auth);
});

// Exposes stream of authentication state changes (logged-in user details)
final authStateProvider = StreamProvider<AppUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
});

// Exposes current authenticated user value
final currentUserProvider = Provider<AppUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.currentUser;
});

// Form state container for UI feedback (loading state, validation errors, success triggers)
class AuthUiState {
  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  const AuthUiState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  AuthUiState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? isSuccess,
  }) {
    return AuthUiState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

// Controller for the UI forms to interact with authentication actions
class AuthNotifier extends StateNotifier<AuthUiState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthUiState());

  Future<void> login(String email, String password) async {
    state = const AuthUiState(isLoading: true);
    try {
      await _repository.signInWithEmailAndPassword(email, password);
      state = const AuthUiState(isSuccess: true);
    } catch (e) {
      state = AuthUiState(errorMessage: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> signup(String email, String password) async {
    state = const AuthUiState(isLoading: true);
    try {
      await _repository.signUpWithEmailAndPassword(email, password);
      state = const AuthUiState(isSuccess: true);
    } catch (e) {
      state = AuthUiState(errorMessage: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    state = const AuthUiState(isLoading: true);
    try {
      await _repository.signOut();
      state = const AuthUiState();
    } catch (e) {
      state = AuthUiState(errorMessage: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthUiState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});
