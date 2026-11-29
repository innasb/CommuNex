import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference<Map<String, dynamic>> _messagesRef(String conversationId) {
    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages');
  }

  /// Send a text message and update conversation metadata
  Future<void> sendTextMessage({
    required String conversationId,
    required String senderId,
    required String senderEmail,
    required String otherUserEmail,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return;

    await _messagesRef(conversationId).add({
      'senderId': senderId,
      'senderEmail': senderEmail,
      'content': trimmed,
      'type': 'text',
      'timestamp': FieldValue.serverTimestamp(),
      'readAt': null,
      'reactions': <String, dynamic>{},
    });

    await _firestore.collection('conversations').doc(conversationId).set({
      'lastMessage': trimmed,
      'lastTimestamp': FieldValue.serverTimestamp(),
      'unreadCounts': {
        otherUserEmail: FieldValue.increment(1),
      },
    }, SetOptions(merge: true));
  }

  /// Upload an image and send an image message
  Future<void> sendImageMessage({
    required String conversationId,
    required String senderId,
    required String senderEmail,
    required String otherUserEmail,
    required XFile imageFile,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage
        .ref()
        .child('chat_images/$conversationId/$timestamp.jpg');

    if (kIsWeb) {
      final bytes = await imageFile.readAsBytes();
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    } else {
      await ref.putFile(File(imageFile.path));
    }

    final downloadUrl = await ref.getDownloadURL();

    await _messagesRef(conversationId).add({
      'senderId': senderId,
      'senderEmail': senderEmail,
      'content': downloadUrl,
      'type': 'image',
      'timestamp': FieldValue.serverTimestamp(),
      'readAt': null,
      'reactions': <String, dynamic>{},
    });

    await _firestore.collection('conversations').doc(conversationId).set({
      'lastMessage': '📷 Photo',
      'lastTimestamp': FieldValue.serverTimestamp(),
      'unreadCounts': {
        otherUserEmail: FieldValue.increment(1),
      },
    }, SetOptions(merge: true));
  }

  /// Mark unread messages from the other user as read & reset unread count
  Future<void> markMessagesAsRead({
    required String conversationId,
    required String currentUserEmail,
    required List<QueryDocumentSnapshot> docs,
  }) async {
    final batch = _firestore.batch();
    bool hasUnread = false;

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['senderEmail'] != currentUserEmail && data['readAt'] == null) {
        batch.update(doc.reference, {'readAt': FieldValue.serverTimestamp()});
        hasUnread = true;
      }
    }

    if (hasUnread) {
      await batch.commit();
    }

    await _firestore.collection('conversations').doc(conversationId).set({
      'unreadCounts': {
        currentUserEmail: 0,
      },
    }, SetOptions(merge: true));
  }

  /// Update typing status for the current user in a conversation
  Future<void> setTypingStatus({
    required String conversationId,
    required String userEmail,
    required bool isTyping,
  }) async {
    await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('typing')
        .doc(userEmail)
        .set({
      'isTyping': isTyping,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Toggle an emoji reaction on a message
  Future<void> toggleReaction({
    required String conversationId,
    required String messageId,
    required String userId,
    required String emoji,
  }) async {
    final msgRef = _messagesRef(conversationId).doc(messageId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(msgRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() ?? {};
      final rawReactions =
          Map<String, dynamic>.from(data['reactions'] ?? {});
      final users = List<String>.from(rawReactions[emoji] ?? []);

      if (users.contains(userId)) {
        users.remove(userId);
      } else {
        users.add(userId);
      }

      if (users.isEmpty) {
        rawReactions.remove(emoji);
      } else {
        rawReactions[emoji] = users;
      }

      transaction.update(msgRef, {'reactions': rawReactions});
    });
  }
}
