import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:communex/core/models/message_model.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/chat_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/empty_state.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/liquid_background.dart';
import 'package:communex/core/widgets/user_avatar.dart';
import 'package:communex/features/chat/widgets/message_bubble.dart';
import 'package:communex/features/chat/widgets/message_input.dart';
import 'package:communex/features/chat/widgets/typing_indicator.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationID;
  final String currentUserEmail;
  final String otherUserEmail;
  final String currentUserID;
  final String currentUserName;

  const ChatScreen({
    super.key,
    required this.conversationID,
    required this.currentUserEmail,
    required this.otherUserEmail,
    required this.currentUserID,
    required this.currentUserName,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  String? _lastSuggestedMessageId;
  List<String> _smartReplies = const [];

  Future<void> _startCall({
    required String otherName,
    String? otherPhotoUrl,
    required CallType type,
  }) async {
    final currentUser = ref.read(currentUserProfileProvider).value;
    final callerName = currentUser?.displayName.isNotEmpty == true
        ? currentUser!.displayName
        : widget.currentUserEmail.split('@')[0];

    final call = await ref.read(callServiceProvider).startCall(
          callerEmail: widget.currentUserEmail,
          callerName: callerName,
          receiverEmail: widget.otherUserEmail,
          receiverName: otherName,
          type: type,
        );

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          callId: call.id,
          peerName: otherName,
          peerPhotoUrl: otherPhotoUrl,
          callType: type,
        ),
      ),
    );
  }

  Future<void> _maybeGenerateSmartReplies(MessageModel latest) async {
    if (!ref.read(smartRepliesEnabledProvider)) return;
    if (latest.senderEmail == widget.currentUserEmail ||
        latest.type != MessageType.text) {
      if (_smartReplies.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _smartReplies = const []);
        });
      }
      return;
    }

    if (_lastSuggestedMessageId == latest.id) return;
    _lastSuggestedMessageId = latest.id;

    final smartReplyService = ref.read(smartReplyServiceProvider);
    if (!smartReplyService.isConfigured) return;

    final suggestions = await smartReplyService.suggestReplies(latest.content);
    if (mounted && _lastSuggestedMessageId == latest.id) {
      setState(() => _smartReplies = suggestions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatService = ref.watch(chatServiceProvider);
    final smartRepliesEnabled = ref.watch(smartRepliesEnabledProvider);
    final effectiveUserId = widget.currentUserID.isNotEmpty
        ? widget.currentUserID
        : (ref.watch(currentUserIdProvider) ?? '');
    final otherUserAsync = ref.watch(userByEmailProvider(widget.otherUserEmail));
    final otherUser = otherUserAsync.value;
    final otherName = otherUser?.displayName.isNotEmpty == true
        ? otherUser!.displayName
        : widget.otherUserEmail.split('@')[0];

    String? presenceText;
    if (otherUser != null) {
      if (otherUser.isOnline) {
        presenceText = 'Online';
      } else if (otherUser.lastSeen != null) {
        presenceText = 'last seen ${timeago.format(otherUser.lastSeen!)}';
      }
    }

    final topPadding = MediaQuery.of(context).padding.top + 82;

    return Scaffold(
      body: LiquidBackground(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('conversations')
                        .doc(widget.conversationID)
                        .collection('messages')
                        .orderBy('timestamp', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs;

                      if (docs.isNotEmpty) {
                        chatService.markMessagesAsRead(
                          conversationId: widget.conversationID,
                          currentUserEmail: widget.currentUserEmail,
                          docs: docs,
                        );
                        _maybeGenerateSmartReplies(
                          MessageModel.fromFirestore(docs.first),
                        );
                      }

                      if (docs.isEmpty) {
                        return Padding(
                          padding: EdgeInsets.only(top: topPadding),
                          child: EmptyState(
                            icon: Icons.waving_hand_rounded,
                            title: 'Say hello to $otherName',
                            subtitle:
                                'Send a message or photo to start the conversation.',
                          ),
                        );
                      }

                      return ListView.builder(
                        reverse: true,
                        itemCount: docs.length,
                        padding: EdgeInsets.only(
                          top: topPadding,
                          bottom: 12,
                        ),
                        itemBuilder: (context, index) {
                          final message =
                              MessageModel.fromFirestore(docs[index]);
                          final isMe =
                              message.senderEmail == widget.currentUserEmail;

                          return MessageBubble(
                            message: message,
                            isMe: isMe,
                            currentUserId: effectiveUserId,
                            onReact: (emoji) {
                              chatService.toggleReaction(
                                conversationId: widget.conversationID,
                                messageId: message.id,
                                userId: effectiveUserId,
                                emoji: emoji,
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('conversations')
                      .doc(widget.conversationID)
                      .collection('typing')
                      .doc(widget.otherUserEmail)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final data =
                        snapshot.data?.data() as Map<String, dynamic>?;
                    final isTyping = data?['isTyping'] == true;
                    if (!isTyping) return const SizedBox.shrink();
                    return TypingIndicator(userName: otherName);
                  },
                ),
                if (smartRepliesEnabled && _smartReplies.isNotEmpty)
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _smartReplies.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final reply = _smartReplies[index];
                        return ActionChip(
                          avatar: const Icon(Icons.auto_awesome, size: 15),
                          label: Text(reply),
                          onPressed: () {
                            setState(() => _smartReplies = const []);
                            chatService.sendTextMessage(
                              conversationId: widget.conversationID,
                              senderId: effectiveUserId,
                              senderEmail: widget.currentUserEmail,
                              otherUserEmail: widget.otherUserEmail,
                              content: reply,
                            );
                          },
                        );
                      },
                    ),
                  ),
                MessageInput(
                  onSendText: (text) => chatService.sendTextMessage(
                    conversationId: widget.conversationID,
                    senderId: effectiveUserId,
                    senderEmail: widget.currentUserEmail,
                    otherUserEmail: widget.otherUserEmail,
                    content: text,
                  ),
                  onSendImage: (imageFile) => chatService.sendImageMessage(
                    conversationId: widget.conversationID,
                    senderId: effectiveUserId,
                    senderEmail: widget.currentUserEmail,
                    otherUserEmail: widget.otherUserEmail,
                    imageFile: imageFile,
                  ),
                  onTypingChanged: (isTyping) => chatService.setTypingStatus(
                    conversationId: widget.conversationID,
                    userEmail: widget.currentUserEmail,
                    isTyping: isTyping,
                  ),
                ),
              ],
            ),
            // Floating frosted glass header
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 12,
              right: 12,
              child: GlassContainer(
                borderRadius: 24,
                blur: 24,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 18),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Hero(
                      tag: 'avatar_${widget.otherUserEmail}',
                      child: UserAvatar(
                        displayName: otherName,
                        photoUrl: otherUser?.photoUrl,
                        radius: 18,
                        isOnline: otherUser?.isOnline ?? false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            otherName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (presenceText != null)
                            Text(
                              presenceText,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: otherUser?.isOnline == true
                                    ? Colors.greenAccent
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.55),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
