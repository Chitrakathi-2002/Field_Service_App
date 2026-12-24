import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_routes.dart';
import '../application/auth_notifier.dart';
import 'auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await ref
        .read(authProvider.notifier)
        .login(email: _emailController.text, password: _passwordController.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    final authState = ref.read(authProvider);
    if (authState.hasError) {
      final err = authState.error;
      showAuthError(
        context,
        err is ApiException ? err.message : 'Unable to sign in. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      subtitle: 'Sign in with your organization account',
      footer: [
        AuthLink(
          text: "Don't have an account? Request access",
          onTap: () => context.push(AppRoutes.register),
        ),
      ],
      child: Form(
        key: _formKey,
        autovalidateMode: fsAutovalidate,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FsTextField(
                label: 'Email Address',
                hint: 'name@company.com',
                controller: _emailController,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: AppSpacing.lg),
              FsTextField(
                label: 'Password',
                hint: 'Enter your password',
                controller: _passwordController,
                prefixIcon: Icons.lock_outline,
                isPassword: true,
                validator: (v) => Validators.required(v, 'Password'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push(AppRoutes.forgotPassword),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FsButton(text: 'SIGN IN', isLoading: _submitting, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
