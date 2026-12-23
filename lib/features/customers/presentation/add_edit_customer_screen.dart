import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_router.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

class AddEditCustomerScreen extends ConsumerStatefulWidget {
  final CustomerModel? existing;
  final bool asDialog;

  const AddEditCustomerScreen({super.key, this.existing, this.asDialog = false});

  /// Opens as a modal popup on tablet/desktop and a full page on compact phones.
  static Future<bool?> open(BuildContext context, {CustomerModel? existing}) {
    if (ScreenSize.of(context).isCompact) {
      final path = existing == null ? '/customers/new' : AppRoutes.editCustomer(existing.id);
      return context.push<bool>(path, extra: existing);
    }
    return showDialog<bool>(
      context: context,
      builder: (_) => AddEditCustomerScreen(existing: existing, asDialog: true),
    );
  }

  @override
  ConsumerState<AddEditCustomerScreen> createState() => _AddEditCustomerScreenState();
}

class _AddEditCustomerScreenState extends ConsumerState<AddEditCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _cityCtrl;
  late String _segment;
  late String _risk;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _companyCtrl = TextEditingController(text: c?.companyName ?? '');
    _contactCtrl = TextEditingController(text: c?.contactPerson ?? '');
    _mobileCtrl = TextEditingController(text: c?.mobile ?? '');
    _emailCtrl = TextEditingController(text: c?.email ?? '');
    _locationCtrl = TextEditingController(text: c?.location ?? '');
    _cityCtrl = TextEditingController(text: c?.city ?? '');
    _segment = c?.segment ?? 'garment';
    _risk = c?.riskCategory ?? 'low';
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _contactCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _locationCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final payload = {
      'company_name': _companyCtrl.text.trim(),
      'contact_person': _contactCtrl.text.trim(),
      'mobile': _mobileCtrl.text.trim(),
      if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
      'segment': _segment,
      'location': _locationCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'risk_category': _risk,
    };

    try {
      final repo = ref.read(customerRepositoryProvider);
      if (_isEdit) {
        await repo.updateCustomer(widget.existing!.id, payload);
      } else {
        await repo.createCustomer(payload);
      }
      ref.invalidate(customersListProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Edit Customer' : 'Add Customer';
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsFormRow(
          left: FsTextField(
            label: 'Company Name',
            hint: 'Apex Garments Pvt Ltd',
            controller: _companyCtrl,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
          ),
          right: FsTextField(
            label: 'Contact Person',
            hint: 'Rajesh Kumar',
            controller: _contactCtrl,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        FsFormRow(
          left: FsTextField(
            label: 'Mobile Number',
            hint: '9822000011',
            controller: _mobileCtrl,
            keyboardType: TextInputType.phone,
            validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
          ),
          right: FsTextField(
            label: 'Email (Optional)',
            hint: 'contact@company.com',
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        FsFormRow(
          left: FsDropdownField<String>(
            label: 'Segment',
            value: _segment,
            items: const [
              DropdownMenuItem(value: 'garment', child: Text('Garment')),
              DropdownMenuItem(value: 'exporter', child: Text('Exporter')),
              DropdownMenuItem(value: 'dealer', child: Text('Dealer')),
              DropdownMenuItem(value: 'd2c', child: Text('D2C Brand')),
            ],
            onChanged: (v) => setState(() => _segment = v ?? 'garment'),
          ),
          right: FsDropdownField<String>(
            label: 'Risk Category',
            value: _risk,
            items: const [
              DropdownMenuItem(value: 'low', child: Text('Low')),
              DropdownMenuItem(value: 'medium', child: Text('Medium')),
              DropdownMenuItem(value: 'high', child: Text('High')),
            ],
            onChanged: (v) => setState(() => _risk = v ?? 'low'),
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        FsFormRow(
          left: FsTextField(
            label: 'Location / Address',
            hint: 'MIDC Industrial Area',
            controller: _locationCtrl,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
          ),
          right: FsTextField(
            label: 'City',
            hint: 'Pune',
            controller: _cityCtrl,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FsFormActions(
          primary: FsButton(
            text: _isEdit ? 'Save Changes' : 'Create Customer',
            isLoading: _saving,
            onPressed: _submit,
          ),
        ),
      ],
    );

    if (widget.asDialog) {
      return FsFormDialog(title: title, formKey: _formKey, child: fields);
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FsFormShell(formKey: _formKey, child: fields),
    );
  }
}
