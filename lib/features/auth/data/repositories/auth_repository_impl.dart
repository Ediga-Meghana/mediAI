import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final fb.FirebaseAuth? _firebaseAuth;
  
  // Broadcast stream controller to dispatch mock login/logout states
  final StreamController<AppUser?> _mockController = StreamController<AppUser?>.broadcast();
  AppUser? _mockUser;
  
  // In-memory database of mock accounts
  final Map<String, String> _mockUsersDb = {
    'test@mediai.com': 'password123',
  };

  AuthRepositoryImpl({fb.FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth {
    if (_firebaseAuth == null) {
      // Ensure the broadcast stream starts with null (no user logged in)
      // Future.microtask ensures listeners are registered before we emit
      Future.microtask(() => _mockController.add(null));
    }
  }

  @override
  Stream<AppUser?> get authStateChanges {
    if (_firebaseAuth != null) {
      return _firebaseAuth!.authStateChanges().map(_mapFirebaseUser);
    }
    return _mockController.stream;
  }

  @override
  AppUser? get currentUser {
    if (_firebaseAuth != null) {
      return _mapFirebaseUser(_firebaseAuth!.currentUser);
    }
    return _mockUser;
  }

  @override
  Future<AppUser> signInWithEmailAndPassword(String email, String password) async {
    if (_firebaseAuth != null) {
      try {
        final credential = await _firebaseAuth!.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = _mapFirebaseUser(credential.user);
        if (user == null) throw Exception('User not found');
        return user;
      } on fb.FirebaseAuthException catch (e) {
        throw Exception(e.message ?? 'Authentication failed');
      }
    } else {
      // Simulate network latency
      await Future.delayed(const Duration(milliseconds: 1000));
      
      if (email.isEmpty || password.isEmpty) {
        throw Exception('Please enter all fields');
      }
      
      if (_mockUsersDb.containsKey(email) && _mockUsersDb[email] == password) {
        _mockUser = AppUser(
          uid: 'mock_uid_${email.hashCode}',
          email: email,
          displayName: email.split('@')[0],
        );
        _mockController.add(_mockUser);
        return _mockUser!;
      } else {
        throw Exception('Invalid email or password. (Use test@mediai.com / password123)');
      }
    }
  }

  @override
  Future<AppUser> signUpWithEmailAndPassword(String email, String password) async {
    if (_firebaseAuth != null) {
      try {
        final credential = await _firebaseAuth!.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = _mapFirebaseUser(credential.user);
        if (user == null) throw Exception('Registration failed');
        return user;
      } on fb.FirebaseAuthException catch (e) {
        throw Exception(e.message ?? 'Registration failed');
      }
    } else {
      // Simulate network latency
      await Future.delayed(const Duration(milliseconds: 1000));
      
      if (email.isEmpty || password.isEmpty) {
        throw Exception('Please enter all fields');
      }
      if (password.length < 6) {
        throw Exception('Password must be at least 6 characters long');
      }
      
      if (_mockUsersDb.containsKey(email)) {
        throw Exception('Email already exists');
      }
      
      _mockUsersDb[email] = password;
      _mockUser = AppUser(
        uid: 'mock_uid_${email.hashCode}',
        email: email,
        displayName: email.split('@')[0],
      );
      _mockController.add(_mockUser);
      return _mockUser!;
    }
  }

  @override
  Future<void> signOut() async {
    if (_firebaseAuth != null) {
      await _firebaseAuth!.signOut();
    } else {
      await Future.delayed(const Duration(milliseconds: 500));
      _mockUser = null;
      _mockController.add(null);
    }
  }

  AppUser? _mapFirebaseUser(fb.User? fbUser) {
    if (fbUser == null) return null;
    return AppUser(
      uid: fbUser.uid,
      email: fbUser.email ?? '',
      displayName: fbUser.displayName,
    );
  }
}
