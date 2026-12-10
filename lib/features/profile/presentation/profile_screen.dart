import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return MainShellLayout(
      title: 'Profile',
      currentNavIndex: 3,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FsCard(
            child: Column(
              children: [
                FsAvatar(name: user.name, radius: 34),
                const SizedBox(height: 12),
                Text(user.name, style: AppTextStyles.titleLarge),
                const SizedBox(height: 4),
                Text(user.email, style: AppTextStyles.bodySecondary),
                const SizedBox(height: 8),
                Chip(
                  label: Text(user.role.displayName),
                  backgroundColor: AppColors.accentLight,
                ),
                const SizedBox(height: 12),
                FsButton(
                  text: 'Edit Profile',
                  type: FsButtonType.secondary,
                  onPressed: () => _showEditProfileDialog(context, ref, user),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FsCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_outlined, color: AppColors.primary),
                  title: const Text('Mobile'),
                  subtitle: Text(user.mobile),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.map_outlined, color: AppColors.primary),
                  title: const Text('Region'),
                  subtitle: Text(user.region ?? 'Not specified'),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_reset, color: AppColors.primary),
                  title: const Text('Change Password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showChangePasswordDialog(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FsButton(
            text: 'Sign Out',
            type: FsButtonType.danger,
            icon: Icons.logout,
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.name);
    final mobileCtrl = TextEditingController(text: user.mobile);
    final regionCtrl = TextEditingController(text: user.region ?? '');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Full Name',
                  hint: 'Your name',
                  controller: nameCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(
                  label: 'Mobile',
                  hint: '10-digit mobile',
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(
                  label: 'Region',
                  hint: 'e.g. West (MH)',
                  controller: regionCtrl,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Save',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref.read(profileRepositoryProvider).updateProfile(
                          name: nameCtrl.text,
                          mobile: mobileCtrl.text,
                          region: regionCtrl.text,
                        );
                    ref.invalidate(authProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(e is ApiException ? e.message : e.toString()),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Change Password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Current Password',
                  hint: 'Enter current password',
                  controller: currentCtrl,
                  isPassword: true,
                  validator: (v) => (v == null || v.length < 6) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                FsTextField(
                  label: 'New Password',
                  hint: 'Min 8 characters',
                  controller: newCtrl,
                  isPassword: true,
                  validator: (v) => (v == null || v.length < 8) ? 'Min 8 chars' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            SizedBox(
              width: 110,
              child: FsButton(
                text: 'Update',
                isLoading: saving,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => saving = true);
                  try {
                    await ref.read(profileRepositoryProvider).changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Password updated successfully'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } catch (e) {
                    setState(() => saving = false);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(e is ApiException ? e.message : e.toString()),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
