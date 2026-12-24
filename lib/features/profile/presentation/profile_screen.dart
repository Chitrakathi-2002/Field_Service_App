import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/theme_version.dart';
import '../../../core/widgets/fs_dialog.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_avatar.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_loader.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../core/validation/validators.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return const Scaffold(body: FsLoader());
    }

    final size = ScreenSize.of(context);

    Widget tile({
      required IconData icon,
      required String title,
      String? subtitle,
      Color? color,
      VoidCallback? onTap,
    }) => Material(
      type: MaterialType.transparency,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: (color ?? AppColors.primary).withValues(alpha: 0.08),
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, color: color ?? AppColors.primary, size: AppIconSize.md),
        ),
        title: Text(title, style: AppTextStyles.titleSmall.copyWith(color: color)),
        subtitle: subtitle == null ? null : Text(subtitle, style: AppTextStyles.bodySecondary),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right, size: AppIconSize.md),
        onTap: onTap,
      ),
    );

    return MainShellLayout(
      title: 'Profile',
      maxContentWidth: ContentWidth.form,
      body: ListView(
        padding: EdgeInsets.all(size.pagePadding),
        children: [
          FsCard(
            padding: const EdgeInsets.all(AppSpacing.lg + 2),
            child: Row(
              children: [
                FsAvatar(name: user.name, radius: size.isCompact ? 28 : 32),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySecondary,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FsStatusBadge(label: user.role.displayName, tone: FsTone.brand),
                    ],
                  ),
                ),
                if (!size.isCompact)
                  OutlinedButton.icon(
                    onPressed: () => _showEditProfileDialog(context, ref, user),
                    icon: const Icon(Icons.edit_outlined, size: AppIconSize.sm),
                    label: const Text('Edit profile'),
                  )
                else
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () => _showEditProfileDialog(context, ref, user),
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
            child: Text('Contact details', style: AppTextStyles.bodySecondary),
          ),
          FsCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: Column(
              children: [
                tile(icon: Icons.phone_outlined, title: 'Mobile', subtitle: user.mobile),
                const Divider(height: 1),
                tile(
                  icon: Icons.map_outlined,
                  title: 'Region',
                  subtitle: user.region ?? 'Not specified',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
            child: Text('Security', style: AppTextStyles.bodySecondary),
          ),
          FsCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: Column(
              children: [
                tile(
                  icon: Icons.lock_reset,
                  title: 'Change password',
                  onTap: () => _showChangePasswordDialog(context, ref),
                ),
                const Divider(height: 1),
                tile(
                  icon: Icons.logout,
                  title: 'Sign out',
                  color: AppColors.error,
                  onTap: () => ref.read(authProvider.notifier).logout(),
                ),
              ],
            ),
          ),
          if (ref.watch(themeChoiceProvider)) ...[
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
              child: Text('Theme (development only)', style: AppTextStyles.bodySecondary),
            ),
            FsCard(
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final version in AppThemeVersion.values)
                    ChoiceChip(
                      label: Text(version.name.toUpperCase()),
                      selected: ref.watch(themeControllerProvider) == version,
                      onSelected: (_) => ref.read(themeControllerProvider.notifier).select(version),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context, WidgetRef ref, UserProfile user) async {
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
            autovalidateMode: fsAutovalidate,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FsTextField(
                  label: 'Full Name',
                  hint: 'Your name',
                  controller: nameCtrl,
                  validator: Validators.minLength(2, 'Required'),
                ),
                const SizedBox(height: AppSpacing.smPlus),
                FsTextField(
                  label: 'Mobile',
                  hint: '10-digit mobile',
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  validator: Validators.minLength(10, 'Min 10 digits'),
                ),
                const SizedBox(height: AppSpacing.smPlus),
                FsTextField(label: 'Region', hint: 'e.g. West (MH)', controller: regionCtrl),
              ],
            ),
          ),
          actions: [
            const FsDialogDismiss.cancel(),
            FsButton(
              width: 110,
              text: 'Save',
              isLoading: saving,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setState(() => saving = true);
                try {
                  await ref
                      .read(profileRepositoryProvider)
                      .updateProfile(
                        name: nameCtrl.text,
                        mobile: mobileCtrl.text,
                        region: regionCtrl.text,
                      );
                  ref.invalidate(authProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setState(() => saving = false);
                  if (ctx.mounted) showFsError(ctx, e);
                }
              },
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
            autovalidateMode: fsAutovalidate,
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
                const SizedBox(height: AppSpacing.smPlus),
                FsTextField(
                  label: 'New Password',
                  hint: 'Min 8 characters',
                  controller: newCtrl,
                  isPassword: true,
                  validator: Validators.newPassword,
                ),
              ],
            ),
          ),
          actions: [
            const FsDialogDismiss.cancel(),
            FsButton(
              width: 110,
              text: 'Update',
              isLoading: saving,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setState(() => saving = true);
                try {
                  await ref
                      .read(profileRepositoryProvider)
                      .changePassword(currentPassword: currentCtrl.text, newPassword: newCtrl.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    showFsSnackBar(
                      context,
                      'Password updated. Please sign in again.',
                      kind: FsSnackKind.success,
                    );
                  }
                  // The server ends every session after a password change.
                  await ref.read(authProvider.notifier).logout();
                } catch (e) {
                  setState(() => saving = false);
                  if (ctx.mounted) showFsError(ctx, e);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
