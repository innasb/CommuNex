import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:communex/core/models/call_model.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _callsRef =>
      _firestore.collection('calls');

  /// Create a new call document in Firestore and return the CallModel
  Future<CallModel> startCall({
    required String callerEmail,
    required String callerName,
    required String receiverEmail,
    required String receiverName,
    required CallType type,
  }) async {
    final docRef = _callsRef.doc();
    final call = CallModel(
      id: docRef.id,
      callerEmail: callerEmail,
      callerName: callerName,
      receiverEmail: receiverEmail,
      receiverName: receiverName,
      participants: [callerEmail, receiverEmail],
      type: type,
      status: CallStatus.ringing,
    );

    await docRef.set(call.toFirestore());
    return call;
  }

  Future<void> acceptCall(String callId) async {
    await _callsRef.doc(callId).update({'status': CallStatus.accepted.name});
  }

  Future<void> declineCall(String callId) async {
    await _callsRef.doc(callId).update({'status': CallStatus.declined.name});
  }

  Future<void> endCall(String callId) async {
    await _callsRef.doc(callId).update({'status': CallStatus.ended.name});
  }

  Stream<CallModel?> watchCall(String callId) {
    return _callsRef.doc(callId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CallModel.fromFirestore(doc);
    });
  }
}
