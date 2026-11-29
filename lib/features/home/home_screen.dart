import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/features/chat/chat_list_screen.dart';
import 'package:communex/features/calls/calls_screen.dart';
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
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.call_outlined),
            selectedIcon: Icon(Icons.call),
            label: 'Calls',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outlined),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
