import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

class AddEditCustomerScreen extends ConsumerStatefulWidget {
  final CustomerModel? existing;

  const AddEditCustomerScreen({super.key, this.existing});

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
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is ApiException ? e.message : e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Customer' : 'Add Customer')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FsCard(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                FsTextField(
                  label: 'Company Name',
                  hint: 'Apex Garments Pvt Ltd',
                  controller: _companyCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Contact Person',
                  hint: 'Rajesh Kumar',
                  controller: _contactCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Mobile Number',
                  hint: '9822000011',
                  controller: _mobileCtrl,
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 10) ? 'Min 10 digits' : null,
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Email (Optional)',
                  hint: 'contact@company.com',
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _segment,
                  decoration: const InputDecoration(
                    labelText: 'Segment',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'garment', child: Text('Garment')),
                    DropdownMenuItem(value: 'exporter', child: Text('Exporter')),
                    DropdownMenuItem(value: 'dealer', child: Text('Dealer')),
                    DropdownMenuItem(value: 'd2c', child: Text('D2C Brand')),
                  ],
                  onChanged: (v) => setState(() => _segment = v ?? 'garment'),
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Location / Address',
                  hint: 'MIDC Industrial Area',
                  controller: _locationCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'City',
                  hint: 'Pune',
                  controller: _cityCtrl,
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _risk,
                  decoration: const InputDecoration(
                    labelText: 'Risk Category',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'low', child: Text('Low')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'high', child: Text('High')),
                  ],
                  onChanged: (v) => setState(() => _risk = v ?? 'low'),
                ),
                const SizedBox(height: 20),
                FsButton(
                  text: _isEdit ? 'Save Changes' : 'Create Customer',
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
