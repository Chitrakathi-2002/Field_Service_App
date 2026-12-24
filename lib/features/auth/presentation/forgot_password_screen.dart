import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_routes.dart';
import '../application/auth_notifier.dart';
import 'auth_scaffold.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _submitting = false;
  String? _sentMessage;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final message = await ref.read(authRepositoryProvider).forgotPassword(_email.text);
      if (mounted) setState(() => _sentMessage = message);
    } on ApiException catch (e) {
      if (mounted) showAuthError(context, e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      subtitle: 'Reset your password',
      showBack: true,
      child: _sentMessage != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  size: AppIconSize.hero,
                  color: AppColors.accent,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(_sentMessage!, style: AppTextStyles.body, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xl),
                FsButton(
                  text: 'I HAVE A RESET CODE',
                  onPressed: () => context.push(AppRoutes.resetPassword),
                ),
              ],
            )
          : Form(
              key: _formKey,
              autovalidateMode: fsAutovalidate,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Enter your account email. We'll send a link and a code that are valid for "
                    '15 minutes.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FsTextField(
                    label: 'Email Address',
                    hint: 'name@company.com',
                    controller: _email,
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FsButton(text: 'SEND RESET LINK', isLoading: _submitting, onPressed: _submit),
                ],
              ),
            ),
    );
  }
}
