import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:communex/core/models/call_model.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/services/call_service.dart';

final callServiceProvider = Provider<CallService>((ref) {
  return CallService();
});

/// Streams incoming ringing calls for the current user
final incomingCallProvider = StreamProvider<CallModel?>((ref) {
  final email = ref.watch(currentUserEmailProvider);
  if (email == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('calls')
      .where('participants', arrayContains: email)
      .snapshots()
      .map((snapshot) {
    for (final doc in snapshot.docs) {
      final call = CallModel.fromFirestore(doc);
      if (call.status == CallStatus.ringing && call.callerEmail != email) {
        return call;
      }
    }
    return null;
  });
});

/// Streams call history for the current user, sorted newest first
final callHistoryProvider = StreamProvider<List<CallModel>>((ref) {
  final email = ref.watch(currentUserEmailProvider);
  if (email == null) return Stream.value(const []);

  return FirebaseFirestore.instance
      .collection('calls')
      .where('participants', arrayContains: email)
      .snapshots()
      .map((snapshot) {
    final calls =
        snapshot.docs.map((doc) => CallModel.fromFirestore(doc)).toList();
    calls.sort((a, b) {
      if (a.timestamp == null && b.timestamp == null) return 0;
      if (a.timestamp == null) return 1;
      if (b.timestamp == null) return -1;
      return b.timestamp!.compareTo(a.timestamp!);
    });
    return calls;
  });
});
