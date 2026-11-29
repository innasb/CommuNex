import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/chat_list_skeleton.dart';
import 'package:communex/core/widgets/empty_state.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/glass_press_scale.dart';
import 'package:communex/core/widgets/user_avatar.dart';
import 'package:communex/features/chat/create_chat_screen.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentEmail = ref.watch(currentUserEmailProvider);
    final currentUid = ref.watch(currentUserIdProvider) ?? '';
    final colorScheme = Theme.of(context).colorScheme;

    if (currentEmail == null) {
      return const ChatListSkeleton();
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Messages',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                GlassPressScale(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateChatScreen(),
                      ),
                    );
                  },
                  child: GlassContainer(
                    borderRadius: 16,
                    padding: const EdgeInsets.all(10),
                    child: Icon(
                      Icons.edit_square,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('conversations')
                  .where('participants', arrayContains: currentEmail)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Something went wrong',
                    subtitle: '${snapshot.error}',
                  );
                }

                if (!snapshot.hasData) {
                  return const ChatListSkeleton();
                }

                final conversations = List<QueryDocumentSnapshot>.from(
                  snapshot.data!.docs,
                )..sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    final aTs = aData['lastTimestamp'] as Timestamp?;
                    final bTs = bData['lastTimestamp'] as Timestamp?;
                    if (aTs == null && bTs == null) return 0;
                    if (aTs == null) return 1;
                    if (bTs == null) return -1;
                    return bTs.compareTo(aTs);
                  });

                if (conversations.isEmpty) {
                  return EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No conversations yet',
                    subtitle: 'Start a new conversation with a friend or colleague.',
                    action: GlassPressScale(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CreateChatScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('New Chat'),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: conversations.length,
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    final data = conversation.data() as Map<String, dynamic>;
                    final participants =
                        List<String>.from(data['participants'] ?? []);
                    final otherUserEmail =
                        participants.firstWhere((e) => e != currentEmail);
                    final lastMessage = (data['lastMessage'] ?? '') as String;
                    final lastTimestamp = data['lastTimestamp'] as Timestamp?;
                    final unreadCounts =
                        Map<String, dynamic>.from(data['unreadCounts'] ?? {});
                    final unreadCount =
                        (unreadCounts[currentEmail] ?? 0) as int;

                    return _StaggeredFadeSlide(
                      index: index,
                      child: _ChatListItem(
                        conversationID: conversation.id,
                        currentUserID: currentUid,
                        currentUserEmail: currentEmail,
                        otherUserEmail: otherUserEmail,
                        lastMessage: lastMessage,
                        lastTimestamp: lastTimestamp,
                        unreadCount: unreadCount,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StaggeredFadeSlide extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggeredFadeSlide({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final delayMs = (index * 45).clamp(0, 300);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 320 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _ChatListItem extends ConsumerWidget {
  final String conversationID;
  final String currentUserID;
  final String currentUserEmail;
  final String otherUserEmail;
  final String lastMessage;
  final Timestamp? lastTimestamp;
  final int unreadCount;

  const _ChatListItem({
    required this.conversationID,
    required this.currentUserID,
    required this.currentUserEmail,
    required this.otherUserEmail,
    required this.lastMessage,
    required this.lastTimestamp,
    required this.unreadCount,
  });

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final dateTime = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inDays == 0) {
      return DateFormat('hh:mm a').format(dateTime);
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return DateFormat('EEE').format(dateTime);
    } else {
      return DateFormat('MM/dd/yy').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final otherUserAsync = ref.watch(userByEmailProvider(otherUserEmail));
    final otherUser = otherUserAsync.value;
    final displayName = otherUser?.displayName.isNotEmpty == true
        ? otherUser!.displayName
        : otherUserEmail.split('@')[0];
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPressScale(
        onTap: () {
          context.push(
            '/chat/$conversationID',
            extra: {
              'currentUserEmail': currentUserEmail,
              'otherUserEmail': otherUserEmail,
              'currentUserID': currentUserID,
              'currentUserName': '',
            },
          );
        },
        child: GlassContainer(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Hero(
                tag: 'avatar_$otherUserEmail',
                child: UserAvatar(
                  displayName: displayName,
                  photoUrl: otherUser?.photoUrl,
                  radius: 24,
                  isOnline: otherUser?.isOnline ?? false,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight:
                            unreadCount > 0 ? FontWeight.w700 : FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lastMessage.isNotEmpty ? lastMessage : 'No messages yet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: unreadCount > 0
                            ? colorScheme.onSurface
                            : colorScheme.onSurface.withValues(alpha: 0.6),
                        fontWeight: unreadCount > 0
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatTimestamp(lastTimestamp),
                    style: TextStyle(
                      color: unreadCount > 0
                          ? colorScheme.primary
                          : colorScheme.onSurface.withValues(alpha: 0.5),
                      fontSize: 11.5,
                      fontWeight:
                          unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  if (unreadCount > 0) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: TextStyle(
                          color: colorScheme.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
