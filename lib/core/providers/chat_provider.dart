import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:communex/core/services/chat_service.dart';
import 'package:communex/core/services/smart_reply_service.dart';

/// Provides the singleton ChatService instance
final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});

/// Provides the singleton SmartReplyService instance
final smartReplyServiceProvider = Provider<SmartReplyService>((ref) {
  return SmartReplyService();
});

/// Toggle for AI smart reply suggestions
final smartRepliesEnabledProvider = StateProvider<bool>((ref) => true);
