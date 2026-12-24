import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_routes.dart';
import '../application/auth_notifier.dart';
import 'auth_scaffold.dart';

/// Completes a reset from the emailed link (token pre-filled) or a pasted code.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String? initialToken;

  const ResetPasswordScreen({super.key, this.initialToken});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _token = TextEditingController(text: widget.initialToken ?? '');
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    for (final c in [_token, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(token: _token.text, newPassword: _password.text);
      // Every session on every device was ended by the server; make sure this one is too.
      await ref.read(authProvider.notifier).logout();
      if (!mounted) return;
      showFsSnackBar(context, 'Password updated. Please sign in.', kind: FsSnackKind.success);
      context.go(AppRoutes.login);
    } on ApiException catch (e) {
      if (mounted) showAuthError(context, e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasToken = widget.initialToken != null && widget.initialToken!.isNotEmpty;
    return AuthScaffold(
      subtitle: 'Choose a new password',
      showBack: true,
      child: Form(
        key: _formKey,
        autovalidateMode: fsAutovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!hasToken) ...[
              FsTextField(
                label: 'Reset Code',
                hint: 'Paste the code from the email',
                controller: _token,
                prefixIcon: Icons.key_outlined,
                validator: Validators.minLength(20, 'Paste the full code from the email'),
              ),
              const SizedBox(height: AppSpacing.mdPlus),
            ],
            FsTextField(
              label: 'New Password',
              hint: '8+ characters with a letter and a number',
              controller: _password,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              validator: Validators.newPassword,
            ),
            const SizedBox(height: AppSpacing.mdPlus),
            FsTextField(
              label: 'Confirm Password',
              hint: 'Re-enter your new password',
              controller: _confirm,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              validator: Validators.matches(() => _password.text),
            ),
            const SizedBox(height: AppSpacing.xl),
            FsButton(text: 'UPDATE PASSWORD', isLoading: _submitting, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
