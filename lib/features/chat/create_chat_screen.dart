import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:communex/core/providers/auth_provider.dart';

class CreateChatScreen extends ConsumerStatefulWidget {
  const CreateChatScreen({super.key});

  @override
  ConsumerState<CreateChatScreen> createState() => _CreateChatScreenState();
}

class _CreateChatScreenState extends ConsumerState<CreateChatScreen> {
  final TextEditingController _textController = TextEditingController();

  void _createChat() async {
    final currentEmail = ref.read(currentUserEmailProvider);
    final currentUid = ref.read(currentUserIdProvider);
    final otherUserEmail = _textController.text.trim();

    if (currentEmail == null) return;

    if (otherUserEmail.isNotEmpty && otherUserEmail != currentEmail) {
      try {
        final newConversation = await FirebaseFirestore.instance
            .collection('conversations')
            .add({
          'participants': [currentEmail, otherUserEmail],
          'lastMessage': '',
          'lastTimestamp': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          Navigator.pop(context);
          context.push(
            '/chat/${newConversation.id}',
            extra: {
              'currentUserEmail': currentEmail,
              'otherUserEmail': otherUserEmail,
              'currentUserID': currentUid ?? '',
              'currentUserName': '',
            },
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Failed to create chat. Please try again.')),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Please enter a valid email different from yours')),
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Chat'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                labelText: 'Enter User Email',
                hintText: 'Enter the email of the user you want to chat with',
                prefixIcon: Icon(Icons.person_search),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 24.0),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _createChat,
                child: const Text('Start Chat'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
