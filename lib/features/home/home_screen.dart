import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:communex/core/models/call_model.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/call_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/liquid_background.dart';
import 'package:communex/features/calls/calls_screen.dart';
import 'package:communex/features/calls/incoming_call_screen.dart';
import 'package:communex/features/chat/chat_list_screen.dart';
import 'package:communex/features/profile/profile_screen.dart';

class Home extends ConsumerStatefulWidget {
  const Home({super.key});

  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    ChatListScreen(),
    CallsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updatePresence(true);
    _initNotifications();
  }

  void _initNotifications() {
    final uid = ref.read(currentUserIdProvider);
    final email = ref.read(currentUserEmailProvider);
    if (uid == null) return;

    ref.read(notificationServiceProvider).initialize(
          uid: uid,
          onNotificationTap: (data) {
            final conversationId = data['conversationId'] as String?;
            final senderEmail = data['senderEmail'] as String?;
            if (conversationId != null && mounted) {
              context.push(
                '/chat/$conversationId',
                extra: {
                  'currentUserEmail': email ?? '',
                  'otherUserEmail': senderEmail ?? '',
                  'currentUserID': uid,
                  'currentUserName': '',
                },
              );
            }
          },
        );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updatePresence(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _updatePresence(false);
    }
  }

  void _updatePresence(bool isOnline) {
    final uid = ref.read(currentUserIdProvider);
    if (uid != null) {
      ref.read(userServiceProvider).setPresence(uid: uid, isOnline: isOnline);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updatePresence(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<CallModel?>>(incomingCallProvider, (prev, next) {
      final prevId = prev?.value?.id;
      final call = next.value;
      if (call != null && call.id != prevId && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => IncomingCallScreen(call: call),
          ),
        );
      }
    });

    return Scaffold(
      extendBody: true,
      body: LiquidBackground(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          child: KeyedSubtree(
            key: ValueKey(_currentIndex),
            child: _screens[_currentIndex],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
          child: _LiquidGlassDock(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _LiquidGlassDock({
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    (icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'Chats'),
    (icon: Icons.call_outlined, activeIcon: Icons.call_rounded, label: 'Calls'),
    (icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassContainer(
      borderRadius: 32,
      blur: 24,
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        height: 56,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / _items.length;

            return Stack(
              children: [
                // Sliding liquid glass indicator pill
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: currentIndex * itemWidth,
                  top: 0,
                  bottom: 0,
                  width: itemWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: colorScheme.primary
                          .withValues(alpha: isDark ? 0.22 : 0.14),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(_items.length, (index) {
                    final item = _items[index];
                    final isSelected = index == currentIndex;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: isSelected ? 1.1 : 1.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutBack,
                              child: Icon(
                                isSelected ? item.activeIcon : item.icon,
                                size: 22,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
