import 'package:flutter_test/flutter_test.dart';
import 'package:communex/core/models/conversation_model.dart';
import 'package:communex/core/models/message_model.dart';
import 'package:communex/core/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('toFirestore serializes fields correctly', () {
      final now = DateTime(2026, 11, 29, 12, 0);
      final user = UserModel(
        uid: 'u1',
        email: 'alice@example.com',
        displayName: 'Alice',
        photoUrl: 'https://example.com/a.jpg',
        status: 'Online',
        isOnline: true,
        lastSeen: now,
        createdAt: now,
      );

      final map = user.toFirestore();
      expect(map['email'], 'alice@example.com');
      expect(map['displayName'], 'Alice');
      expect(map['photoUrl'], 'https://example.com/a.jpg');
      expect(map['isOnline'], true);
    });

    test('copyWith updates only specified fields', () {
      final user = UserModel(
        uid: 'u1',
        email: 'alice@example.com',
        displayName: 'Alice',
        createdAt: DateTime(2026, 1, 1),
      );

      final updated = user.copyWith(displayName: 'Alice B', isOnline: true);
      expect(updated.displayName, 'Alice B');
      expect(updated.isOnline, true);
      expect(updated.email, 'alice@example.com');
      expect(updated.uid, 'u1');
    });
  });

  group('ConversationModel', () {
    test('toFirestore includes participants, lastMessage, and unreadCounts', () {
      const conv = ConversationModel(
        id: 'c1',
        participantIds: ['a@test.com', 'b@test.com'],
        lastMessage: 'Hello',
        unreadCounts: {'b@test.com': 2},
      );

      final map = conv.toFirestore();
      expect(map['participants'], ['a@test.com', 'b@test.com']);
      expect(map['lastMessage'], 'Hello');
      expect(map['unreadCounts'], {'b@test.com': 2});
    });
  });

  group('MessageModel', () {
    test('isRead returns false when readAt is null', () {
      const msg = MessageModel(
        id: 'm1',
        senderId: 'u1',
        senderEmail: 'a@test.com',
        content: 'Hi',
      );
      expect(msg.isRead, false);
    });

    test('isRead returns true when readAt is set', () {
      final msg = MessageModel(
        id: 'm1',
        senderId: 'u1',
        senderEmail: 'a@test.com',
        content: 'Hi',
        readAt: DateTime.now(),
      );
      expect(msg.isRead, true);
    });

    test('toFirestore serializes message type and reactions', () {
      const msg = MessageModel(
        id: 'm2',
        senderId: 'u1',
        senderEmail: 'a@test.com',
        content: 'https://example.com/img.jpg',
        type: MessageType.image,
        reactions: {
          '👍': ['u2']
        },
      );

      final map = msg.toFirestore();
      expect(map['type'], 'image');
      expect(map['content'], 'https://example.com/img.jpg');
      expect(map['reactions'], {
        '👍': ['u2']
      });
    });
  });
}
