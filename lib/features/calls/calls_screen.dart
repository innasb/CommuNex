import 'package:flutter/material.dart';
import 'package:communex/core/widgets/empty_state.dart';

class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              'Calls',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const Expanded(
            child: EmptyState(
              icon: Icons.phone_in_talk_rounded,
              title: 'Voice & Video Calls',
              subtitle:
                  'Crystal-clear real-time voice and video calling is coming soon.',
            ),
          ),
        ],
      ),
    );
  }
}
