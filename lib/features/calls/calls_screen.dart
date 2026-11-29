import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:communex/core/models/call_model.dart';
import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/call_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/chat_list_skeleton.dart';
import 'package:communex/core/widgets/empty_state.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/glass_press_scale.dart';
import 'package:communex/core/widgets/user_avatar.dart';
import 'package:communex/features/calls/call_screen.dart';

class CallsScreen extends ConsumerWidget {
  const CallsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callsAsync = ref.watch(callHistoryProvider);
    final currentEmail = ref.watch(currentUserEmailProvider) ?? '';
    final currentUser = ref.watch(currentUserProfileProvider).value;
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Calls',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          Expanded(
            child: callsAsync.when(
              loading: () => const ChatListSkeleton(),
              error: (e, _) => EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load calls',
                subtitle: '$e',
              ),
              data: (calls) {
                if (calls.isEmpty) {
                  return const EmptyState(
                    icon: Icons.phone_in_talk_rounded,
                    title: 'No calls yet',
                    subtitle:
                        'Open any chat and tap the phone or video icon to start a call.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: calls.length,
                  itemBuilder: (context, index) {
                    final call = calls[index];
                    final isOutgoing = call.callerEmail == currentEmail;
                    final peerEmail =
                        isOutgoing ? call.receiverEmail : call.callerEmail;
                    final peerName = isOutgoing
                        ? (call.receiverName.isNotEmpty
                            ? call.receiverName
                            : peerEmail.split('@')[0])
                        : (call.callerName.isNotEmpty
                            ? call.callerName
                            : peerEmail.split('@')[0]);
                    final isMissed = call.status == CallStatus.declined ||
                        (!isOutgoing && call.status == CallStatus.ended);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassPressScale(
                        onTap: () async {
                          final callerName =
                              currentUser?.displayName.isNotEmpty == true
                                  ? currentUser!.displayName
                                  : currentEmail.split('@')[0];
                          final newCall =
                              await ref.read(callServiceProvider).startCall(
                                    callerEmail: currentEmail,
                                    callerName: callerName,
                                    receiverEmail: peerEmail,
                                    receiverName: peerName,
                                    type: call.type,
                                  );
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CallScreen(
                                  callId: newCall.id,
                                  peerName: peerName,
                                  callType: call.type,
                                ),
                              ),
                            );
                          }
                        },
                        child: GlassContainer(
                          borderRadius: 20,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              UserAvatar(displayName: peerName, radius: 22),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      peerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Icon(
                                          isOutgoing
                                              ? Icons.call_made_rounded
                                              : Icons.call_received_rounded,
                                          size: 14,
                                          color: isMissed
                                              ? Colors.redAccent
                                              : Colors.greenAccent,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '${call.status.name} • ${call.timestamp != null ? DateFormat('MMM d, hh:mm a').format(call.timestamp!) : ''}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurface
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                call.type == CallType.video
                                    ? Icons.videocam_rounded
                                    : Icons.call_rounded,
                                color: colorScheme.primary,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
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
