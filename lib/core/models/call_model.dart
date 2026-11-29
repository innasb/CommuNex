import 'package:cloud_firestore/cloud_firestore.dart';

enum CallType { voice, video }

enum CallStatus { ringing, accepted, declined, ended }

class CallModel {
  final String id;
  final String callerEmail;
  final String callerName;
  final String receiverEmail;
  final String receiverName;
  final List<String> participants;
  final CallType type;
  final CallStatus status;
  final DateTime? timestamp;

  const CallModel({
    required this.id,
    required this.callerEmail,
    required this.callerName,
    required this.receiverEmail,
    required this.receiverName,
    required this.participants,
    required this.type,
    required this.status,
    this.timestamp,
  });

  factory CallModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CallModel(
      id: doc.id,
      callerEmail: data['callerEmail'] ?? '',
      callerName: data['callerName'] ?? '',
      receiverEmail: data['receiverEmail'] ?? '',
      receiverName: data['receiverName'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      type: data['type'] == 'video' ? CallType.video : CallType.voice,
      status: CallStatus.values.firstWhere(
        (e) => e.name == (data['status'] ?? 'ended'),
        orElse: () => CallStatus.ended,
      ),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'callerEmail': callerEmail,
      'callerName': callerName,
      'receiverEmail': receiverEmail,
      'receiverName': receiverName,
      'participants': participants,
      'type': type.name,
      'status': status.name,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}
