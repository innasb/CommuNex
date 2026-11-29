import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, image, audio, file }

class MessageModel {
  final String id;
  final String senderId;
  final String senderEmail;
  final String content;
  final MessageType type;
  final DateTime? timestamp;
  final DateTime? readAt;
  final String? replyToId;
  final Map<String, List<String>> reactions;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.content,
    this.type = MessageType.text,
    this.timestamp,
    this.readAt,
    this.replyToId,
    this.reactions = const {},
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderEmail: data['senderEmail'] ?? '',
      content: data['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == (data['type'] ?? 'text'),
        orElse: () => MessageType.text,
      ),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      replyToId: data['replyToId'],
      reactions: (data['reactions'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, List<String>.from(value)),
          ) ??
          {},
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'content': content,
      'type': type.name,
      'timestamp': FieldValue.serverTimestamp(),
      'readAt': readAt != null ? Timestamp.fromDate(readAt!) : null,
      'replyToId': replyToId,
      'reactions': reactions,
    };
  }

  bool get isRead => readAt != null;
}
