import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:communex/core/models/user_model.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/services/notification_service.dart';
import 'package:communex/core/services/user_service.dart';

/// Provides the singleton UserService instance
final userServiceProvider = Provider<UserService>((ref) {
  return UserService();
});

/// Provides the singleton NotificationService instance
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Streams the current user's profile document from Firestore
final currentUserProfileProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) {
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  });
});

/// Fetches any user's profile by UID
final userByIdProvider =
    StreamProvider.family<UserModel?, String>((ref, uid) {
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) {
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  });
});

/// Fetches any user's profile by email
final userByEmailProvider =
    StreamProvider.family<UserModel?, String>((ref, email) {
  return FirebaseFirestore.instance
      .collection('users')
      .where('email', isEqualTo: email)
      .limit(1)
      .snapshots()
      .map((snapshot) {
    if (snapshot.docs.isEmpty) return null;
    return UserModel.fromFirestore(snapshot.docs.first);
  });
});

/// Provider to manage theme mode preference
final themeModeProvider = StateProvider<bool>((ref) => false);
