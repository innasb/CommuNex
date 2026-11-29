import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:communex/core/models/message_model.dart';
import 'package:communex/core/theme/app_theme.dart';
import 'package:communex/core/widgets/chat_list_skeleton.dart';
import 'package:communex/core/widgets/empty_state.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/glass_press_scale.dart';
import 'package:communex/core/widgets/user_avatar.dart';
import 'package:communex/features/auth/login_screen.dart';
import 'package:communex/features/chat/widgets/message_bubble.dart';
import 'package:communex/features/chat/widgets/typing_indicator.dart';

void main() {
  Widget wrap(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('GlassContainer renders child widget', (tester) async {
    await tester.pumpWidget(
      wrap(const GlassContainer(child: Text('Glass Content'))),
    );
    expect(find.text('Glass Content'), findsOneWidget);
  });

  testWidgets('GlassPressScale triggers onTap callback', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        GlassPressScale(
          onTap: () => tapped = true,
          child: const Text('Tap Me'),
        ),
      ),
    );
    await tester.tap(find.text('Tap Me'));
    await tester.pumpAndSettle();
    expect(tapped, true);
  });

  testWidgets('EmptyState displays icon, title, subtitle, and action',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        EmptyState(
          icon: Icons.chat_bubble_outline,
          title: 'Nothing here',
          subtitle: 'Start a chat',
          action: ElevatedButton(
            onPressed: () {},
            child: const Text('Create'),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Start a chat'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });

  testWidgets('ChatListSkeleton renders shimmer placeholders', (tester) async {
    await tester.pumpWidget(wrap(const ChatListSkeleton(itemCount: 3)));
    expect(find.byType(ChatListSkeleton), findsOneWidget);
  });

  testWidgets('UserAvatar shows online indicator when isOnline is true',
      (tester) async {
    await tester.pumpWidget(
      wrap(const UserAvatar(displayName: 'Bob', isOnline: true)),
    );
    expect(find.text('B'), findsOneWidget);
    expect(find.byType(Positioned), findsOneWidget);
  });

  testWidgets('MessageBubble renders text content and read checkmarks',
      (tester) async {
    final msg = MessageModel(
      id: 'm1',
      senderId: 'u1',
      senderEmail: 'me@test.com',
      content: 'Hello Liquid Glass!',
      timestamp: DateTime(2026, 11, 29, 10, 30),
      readAt: DateTime(2026, 11, 29, 10, 31),
      reactions: const {
        '❤️': ['u2']
      },
    );

    await tester.pumpWidget(
      wrap(
        MessageBubble(
          message: msg,
          isMe: true,
          currentUserId: 'u1',
          onReact: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hello Liquid Glass!'), findsOneWidget);
    expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);
    expect(find.text('❤️ 1'), findsOneWidget);
  });

  testWidgets('MessageBubble triggers onReact when reaction chip is tapped',
      (tester) async {
    String? reactedEmoji;
    const msg = MessageModel(
      id: 'm2',
      senderId: 'u2',
      senderEmail: 'other@test.com',
      content: 'Nice!',
      reactions: {
        '👍': ['u1']
      },
    );

    await tester.pumpWidget(
      wrap(
        MessageBubble(
          message: msg,
          isMe: false,
          currentUserId: 'u1',
          onReact: (emoji) => reactedEmoji = emoji,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('👍 1'));
    expect(reactedEmoji, '👍');
  });

  testWidgets('TypingIndicator displays user name', (tester) async {
    await tester.pumpWidget(wrap(const TypingIndicator(userName: 'Alice')));
    expect(find.text('Alice is typing'), findsOneWidget);
  });

  testWidgets('LoginScreen validates empty email and short password',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));

    await tester.tap(find.text('Sign In').last);
    await tester.pump();

    expect(find.text('Enter an email'), findsOneWidget);
    expect(find.text('Enter a password 6+ chars long'), findsOneWidget);
  });
}
