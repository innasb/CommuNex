import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:communex/core/services/auth_service.dart';

/// Provides the singleton AuthService instance
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// Streams the current Firebase auth state (logged in / logged out)
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

/// Provides the current user's UID (or null)
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.uid;
});

/// Provides the current user's email (or null)
final currentUserEmailProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).value?.email;
});
