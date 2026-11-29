import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/chat_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/user_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isUploading = false;

  Future<void> _pickAndUploadAvatar(String uid) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null) return;

    setState(() => _isUploading = true);
    try {
      await ref.read(userServiceProvider).uploadAvatar(
            uid: uid,
            imageFile: picked,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _editField({
    required String uid,
    required String title,
    required String initialValue,
    required Future<void> Function(String value) onSave,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Enter $title',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result != null && result.trim().isNotEmpty) {
      await onSave(result.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = ref.watch(authServiceProvider);
    final userProfile = ref.watch(currentUserProfileProvider);
    final isDark = ref.watch(themeModeProvider);
    final smartRepliesEnabled = ref.watch(smartRepliesEnabledProvider);
    final userService = ref.watch(userServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: userProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('No profile found'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 16),
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      onTap: _isUploading
                          ? null
                          : () => _pickAndUploadAvatar(user.uid),
                      child: _isUploading
                          ? const CircleAvatar(
                              radius: 50,
                              child: CircularProgressIndicator(),
                            )
                          : UserAvatar(
                              displayName: user.displayName,
                              photoUrl: user.photoUrl,
                              radius: 50,
                              isOnline: user.isOnline,
                            ),
                    ),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                        onPressed: _isUploading
                            ? null
                            : () => _pickAndUploadAvatar(user.uid),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  user.displayName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  user.email,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Display Name'),
                subtitle: Text(user.displayName),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () => _editField(
                  uid: user.uid,
                  title: 'Display Name',
                  initialValue: user.displayName,
                  onSave: (val) => userService.updateProfile(
                    uid: user.uid,
                    displayName: val,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Status'),
                subtitle: Text(user.status ?? 'Hey there! I am using CommuNex'),
                trailing: const Icon(Icons.edit_outlined, size: 20),
                onTap: () => _editField(
                  uid: user.uid,
                  title: 'Status',
                  initialValue: user.status ?? '',
                  onSave: (val) => userService.updateProfile(
                    uid: user.uid,
                    status: val,
                  ),
                ),
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Toggle dark theme'),
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                value: isDark,
                onChanged: (value) {
                  ref.read(themeModeProvider.notifier).state = value;
                },
              ),
              SwitchListTile(
                title: const Text('AI Smart Replies'),
                subtitle: const Text('Suggest quick replies with Gemini'),
                secondary: const Icon(Icons.auto_awesome),
                value: smartRepliesEnabled,
                onChanged: (value) {
                  ref.read(smartRepliesEnabledProvider.notifier).state = value;
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Sign Out',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  await authService.signOut();
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
