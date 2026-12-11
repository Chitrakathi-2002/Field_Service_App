import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../dashboard/application/dashboard_provider.dart';
import '../application/customers_provider.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(customerRepositoryProvider).createCustomer(
            customerName: _nameCtrl.text,
            mobileNumber: _mobileCtrl.text,
            email: _emailCtrl.text,
            address: _addressCtrl.text,
          );
      ref.invalidate(myCustomersProvider);
      ref.invalidate(executiveDashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer added successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go('/executive/customers');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final msg = e is ApiException ? e.message : 'Unable to save customer.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainShellLayout(
      title: 'Add Customer',
      currentNavIndex: 2,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FsCard(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FsTextField(
                  label: 'Customer Name',
                  hint: 'Enter customer full or business name',
                  controller: _nameCtrl,
                  prefixIcon: Icons.person_outline,
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Customer name is required' : null,
                ),
                const SizedBox(height: 14),
                FsTextField(
                  label: 'Mobile Number',
                  hint: '9876543210',
                  controller: _mobileCtrl,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Enter a valid mobile number'
                      : null,
                ),
                const SizedBox(height: 14),
                FsTextField(
                  label: 'Email Address (optional)',
                  hint: 'customer@example.com',
                  controller: _emailCtrl,
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v != null && v.trim().isNotEmpty && !v.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                FsTextField(
                  label: 'Address (optional)',
                  hint: 'Street, city, landmark',
                  controller: _addressCtrl,
                  prefixIcon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 22),
                FsButton(
                  text: 'SAVE CUSTOMER',
                  isLoading: _saving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
