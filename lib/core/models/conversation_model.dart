import 'package:cloud_firestore/cloud_firestore.dart';

class ConversationModel {
  final String id;
  final List<String> participantIds;
  final String lastMessage;
  final DateTime? lastTimestamp;
  final Map<String, int> unreadCounts;

  const ConversationModel({
    required this.id,
    required this.participantIds,
    required this.lastMessage,
    this.lastTimestamp,
    this.unreadCounts = const {},
  });

  factory ConversationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ConversationModel(
      id: doc.id,
      participantIds: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastTimestamp: (data['lastTimestamp'] as Timestamp?)?.toDate(),
      unreadCounts: Map<String, int>.from(data['unreadCounts'] ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'participants': participantIds,
      'lastMessage': lastMessage,
      'lastTimestamp': lastTimestamp != null
          ? Timestamp.fromDate(lastTimestamp!)
          : FieldValue.serverTimestamp(),
      'unreadCounts': unreadCounts,
    };
  }
}
