import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';

import 'package:communex/core/models/message_model.dart';
import 'package:communex/core/widgets/glass_container.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final String currentUserId;
  final void Function(String emoji) onReact;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.currentUserId,
    required this.onReact,
  });

  static const List<String> _reactionEmojis = [
    '👍',
    '❤️',
    '😂',
    '😮',
    '😢',
    '🙏'
  ];

  void _showReactionPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GlassContainer(
            borderRadius: 28,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _reactionEmojis.map((emoji) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    onReact(emoji);
                  },
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 28),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  void _openFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(imageUrl),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeText = message.timestamp != null
        ? DateFormat('hh:mm a').format(message.timestamp!)
        : '';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(isMe ? 12 * (1 - value) : -12 * (1 - value), 6 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 3.5),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: () => _showReactionPicker(context),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                child: GlassContainer(
                  borderRadius: 20,
                  blur: 16,
                  tintColor: isMe ? colorScheme.primary : Colors.white,
                  opacity: isMe
                      ? (isDark ? 0.28 : 0.85)
                      : (isDark ? 0.09 : 0.72),
                  padding: message.type == MessageType.image
                      ? const EdgeInsets.all(5.0)
                      : const EdgeInsets.symmetric(
                          horizontal: 14.0,
                          vertical: 10.0,
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (message.type == MessageType.image)
                        GestureDetector(
                          onTap: () =>
                              _openFullScreenImage(context, message.content),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15.0),
                            child: CachedNetworkImage(
                              imageUrl: message.content,
                              width: 220,
                              height: 220,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const SizedBox(
                                width: 220,
                                height: 220,
                                child:
                                    Center(child: CircularProgressIndicator()),
                              ),
                              errorWidget: (context, url, error) =>
                                  const SizedBox(
                                width: 220,
                                height: 120,
                                child: Center(child: Icon(Icons.broken_image)),
                              ),
                            ),
                          ),
                        )
                      else
                        Text(
                          message.content,
                          style: TextStyle(
                            color: isMe
                                ? (isDark ? Colors.white : Colors.white)
                                : colorScheme.onSurface,
                            fontSize: 15.0,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: message.type == MessageType.image
                            ? const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2)
                            : EdgeInsets.zero,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeText,
                              style: TextStyle(
                                fontSize: 10,
                                color: isMe
                                    ? Colors.white.withValues(alpha: 0.75)
                                    : colorScheme.onSurface
                                        .withValues(alpha: 0.55),
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.done_all_rounded,
                                size: 14,
                                color: message.isRead
                                    ? Colors.lightBlueAccent
                                    : Colors.white.withValues(alpha: 0.65),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (message.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Wrap(
                  spacing: 4,
                  children: message.reactions.entries.map((entry) {
                    final hasReacted = entry.value.contains(currentUserId);
                    return GestureDetector(
                      onTap: () => onReact(entry.key),
                      child: GlassContainer(
                        borderRadius: 12,
                        blur: 10,
                        tintColor:
                            hasReacted ? colorScheme.primary : Colors.white,
                        opacity: hasReacted ? 0.25 : 0.12,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        child: Text(
                          '${entry.key} ${entry.value.length}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
