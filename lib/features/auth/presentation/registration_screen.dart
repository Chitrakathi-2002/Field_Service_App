import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/auth_background.dart';
import '../application/auth_notifier.dart';
import '../data/auth_models.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  UserRole _selectedRole = UserRole.fieldSalesExecutive;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            fullName: _nameCtrl.text,
            email: _emailCtrl.text,
            mobileNumber: _mobileCtrl.text,
            password: _passwordCtrl.text,
            confirmPassword: _confirmCtrl.text,
            role: _selectedRole,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Registration successful! Please sign in with your credentials.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      final msg = e is ApiException
          ? e.message
          : 'Registration failed. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.go('/login'),
                  icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                  tooltip: 'Back to Login',
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AuthBrandHeader(),
                          const SizedBox(height: 20),
                          FsCard(
                            padding: const EdgeInsets.all(24),
                            borderRadius: 24,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        'Create Account',
                                        style: AppTextStyles.titleLarge
                                            .copyWith(color: AppColors.primary),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Register as a Sales Supervisor or Field Sales Executive',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  FsTextField(
                                    label: 'Full Name',
                                    hint: 'Enter your full name',
                                    controller: _nameCtrl,
                                    prefixIcon: Icons.person_outline,
                                    validator: (v) =>
                                        (v == null || v.trim().length < 2)
                                        ? 'Enter full name'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  FsTextField(
                                    label: 'Email Address',
                                    hint: 'name@company.com',
                                    controller: _emailCtrl,
                                    prefixIcon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) =>
                                        (v == null || !v.contains('@'))
                                        ? 'Enter a valid email'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  FsTextField(
                                    label: 'Mobile Number',
                                    hint: '9876543210',
                                    controller: _mobileCtrl,
                                    prefixIcon: Icons.phone_outlined,
                                    keyboardType: TextInputType.phone,
                                    validator: (v) =>
                                        (v == null || v.trim().length < 10)
                                        ? 'Enter a valid mobile number'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<UserRole>(
                                    initialValue: _selectedRole,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      labelText: 'Select Role',
                                      prefixIcon: const Icon(
                                        Icons.badge_outlined,
                                      ),
                                      filled: true,
                                      fillColor: AppColors.surfaceAlt,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: UserRole.salesSupervisor,
                                        child: Text('Sales Supervisor'),
                                      ),
                                      DropdownMenuItem(
                                        value: UserRole.fieldSalesExecutive,
                                        child: Text('Field Sales Executive'),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedRole = val);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  FsTextField(
                                    label: 'Password',
                                    hint: 'Min 8 chars (upper, lower, digit)',
                                    controller: _passwordCtrl,
                                    prefixIcon: Icons.lock_outline,
                                    isPassword: true,
                                    validator: (v) {
                                      if (v == null || v.length < 8) {
                                        return 'Password must be at least 8 characters';
                                      }
                                      if (!RegExp(r'[A-Z]').hasMatch(v) ||
                                          !RegExp(r'[a-z]').hasMatch(v) ||
                                          !RegExp(r'[0-9]').hasMatch(v)) {
                                        return 'Include uppercase, lowercase, and digit';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  FsTextField(
                                    label: 'Confirm Password',
                                    hint: 'Re-enter password',
                                    controller: _confirmCtrl,
                                    prefixIcon: Icons.lock_outline,
                                    isPassword: true,
                                    validator: (v) {
                                      if (v != _passwordCtrl.text) {
                                        return 'Passwords do not match';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 22),
                                  FsButton(
                                    text: 'REGISTER',
                                    isLoading: _submitting,
                                    onPressed: _submit,
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      const Text(
                                        'Already have an account? ',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                      TextButton(
                                        onPressed: () => context.go('/login'),
                                        child: const Text('Login'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
