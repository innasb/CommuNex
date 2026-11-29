import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:communex/core/theme/app_theme.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/features/auth/login_screen.dart';
import 'package:communex/features/auth/register_screen.dart';
import 'package:communex/features/auth/forgot_password_screen.dart';
import 'package:communex/features/home/home_screen.dart';
import 'package:communex/features/chat/chat_screen.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = authState.value != null;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password';

      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const Home(),
      ),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (context, state) {
          final conversationId = state.pathParameters['conversationId']!;
          final extra = state.extra as Map<String, String>? ?? {};
          return ChatScreen(
            conversationID: conversationId,
            currentUserEmail: extra['currentUserEmail'] ?? '',
            otherUserEmail: extra['otherUserEmail'] ?? '',
            currentUserID: extra['currentUserID'] ?? '',
            currentUserName: extra['currentUserName'] ?? '',
          );
        },
      ),
    ],
  );
});

class CommuNexApp extends ConsumerWidget {
  const CommuNexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    final isDark = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'CommuNex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}
