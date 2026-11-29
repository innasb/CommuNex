import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:communex/core/providers/auth_provider.dart';
import 'package:communex/core/providers/chat_provider.dart';
import 'package:communex/core/providers/user_provider.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/glass_press_scale.dart';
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
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: userProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('No profile found'));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            children: [
              Text(
                'Profile',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              GlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        GlassPressScale(
                          onTap: _isUploading
                              ? null
                              : () => _pickAndUploadAvatar(user.uid),
                          child: _isUploading
                              ? const CircleAvatar(
                                  radius: 48,
                                  child: CircularProgressIndicator(),
                                )
                              : UserAvatar(
                                  displayName: user.displayName,
                                  photoUrl: user.photoUrl,
                                  radius: 48,
                                  isOnline: user.isOnline,
                                ),
                        ),
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: colorScheme.primary,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: colorScheme.onPrimary,
                            ),
                            onPressed: _isUploading
                                ? null
                                : () => _pickAndUploadAvatar(user.uid),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      user.displayName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person_outline_rounded),
                      title: const Text('Display Name'),
                      subtitle: Text(user.displayName),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
                    Divider(
                      height: 1,
                      indent: 56,
                      color: colorScheme.onSurface.withValues(alpha: 0.08),
                    ),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('Status'),
                      subtitle:
                          Text(user.status ?? 'Hey there! I am using CommuNex'),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassContainer(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Dark Mode'),
                      subtitle: const Text('Persisted across sessions'),
                      secondary: Icon(isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded),
                      value: isDark,
                      onChanged: (value) {
                        ref.read(themeModeProvider.notifier).setDarkMode(value);
                      },
                    ),
                    Divider(
                      height: 1,
                      indent: 56,
                      color: colorScheme.onSurface.withValues(alpha: 0.08),
                    ),
                    SwitchListTile(
                      title: const Text('AI Smart Replies'),
                      subtitle: const Text('Suggest quick replies with Gemini'),
                      secondary: const Icon(Icons.auto_awesome_rounded),
                      value: smartRepliesEnabled,
                      onChanged: (value) {
                        ref.read(smartRepliesEnabledProvider.notifier).state =
                            value;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassPressScale(
                onTap: () async {
                  await authService.signOut();
                  if (context.mounted) context.go('/login');
                },
                child: GlassContainer(
                  tintColor: Colors.redAccent,
                  opacity: isDark ? 0.10 : 0.12,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, color: Colors.redAccent),
                      SizedBox(width: 8),
                      Text(
                        'Sign Out',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
