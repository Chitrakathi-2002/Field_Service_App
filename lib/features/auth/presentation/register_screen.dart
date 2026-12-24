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

/// Self-service access request. The account stays pending until an administrator approves it
/// and assigns a role; the requester never chooses their own role.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _submittedMessage;

  @override
  void dispose() {
    for (final c in [_name, _email, _mobile, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final message = await ref
          .read(authRepositoryProvider)
          .register(
            name: _name.text,
            email: _email.text,
            mobile: _mobile.text,
            password: _password.text,
          );
      if (mounted) setState(() => _submittedMessage = message);
    } on ApiException catch (e) {
      if (mounted) showAuthError(context, e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _submittedMessage != null;
    return AuthScaffold(
      subtitle: done ? 'Request submitted' : 'Request access to your organization',
      showBack: true,
      footer: [
        AuthLink(text: 'Already approved? Sign in', onTap: () => context.go(AppRoutes.login)),
      ],
      child: done ? _Submitted(message: _submittedMessage!) : _form(),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      autovalidateMode: fsAutovalidate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FsTextField(
            label: 'Full Name',
            hint: 'As on your employee ID',
            controller: _name,
            prefixIcon: Icons.person_outline,
            validator: Validators.name,
          ),
          const SizedBox(height: AppSpacing.mdPlus),
          FsTextField(
            label: 'Work Email',
            hint: 'name@company.com',
            controller: _email,
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.email,
          ),
          const SizedBox(height: AppSpacing.mdPlus),
          FsTextField(
            label: 'Mobile Number',
            hint: '9876543210',
            controller: _mobile,
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: Validators.mobile,
          ),
          const SizedBox(height: AppSpacing.mdPlus),
          FsTextField(
            label: 'Password',
            hint: '8+ characters with a letter and a number',
            controller: _password,
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            validator: Validators.newPassword,
          ),
          const SizedBox(height: AppSpacing.mdPlus),
          FsTextField(
            label: 'Confirm Password',
            hint: 'Re-enter your password',
            controller: _confirm,
            prefixIcon: Icons.lock_outline,
            isPassword: true,
            validator: Validators.matches(() => _password.text),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'An administrator reviews every request and assigns your role and team.',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: AppSpacing.xl),
          FsButton(text: 'SUBMIT REQUEST', isLoading: _submitting, onPressed: _submit),
        ],
      ),
    );
  }
}

class _Submitted extends StatelessWidget {
  final String message;

  const _Submitted({required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.mark_email_read_outlined, size: AppIconSize.hero, color: AppColors.accent),
        const SizedBox(height: AppSpacing.md),
        Text(message, style: AppTextStyles.body, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xl),
        FsButton(text: 'BACK TO SIGN IN', onPressed: () => context.go(AppRoutes.login)),
      ],
    );
  }
}
