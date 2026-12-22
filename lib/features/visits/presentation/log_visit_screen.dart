import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../customers/data/customer_models.dart';
import '../data/visit_repository.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  final CustomerModel customer;

  const LogVisitScreen({super.key, required this.customer});

  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _meetingPersonCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  String _purpose = 'Follow-up';
  bool _orderExpected = false;
  bool _issuesRaised = false;
  bool _saving = false;

  @override
  void dispose() {
    _meetingPersonCtrl.dispose();
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:00';

    try {
      await ref.read(visitRepositoryProvider).createVisit({
        'customer_id': widget.customer.id,
        'visit_date': dateStr,
        'visit_time': timeStr,
        'visit_purpose': _purpose,
        'meeting_person': _meetingPersonCtrl.text.trim(),
        'discussion_summary': _summaryCtrl.text.trim(),
        'order_expected': _orderExpected,
        'issues_raised': _issuesRaised,
        'status': 'completed',
      });
      ref.invalidate(visitsListProvider);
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
      appBar: AppBar(title: Text('Log Visit • ${widget.customer.companyName}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FsCard(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _purpose,
                  decoration: const InputDecoration(
                    labelText: 'Visit Purpose',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Follow-up', child: Text('Follow-up')),
                    DropdownMenuItem(value: 'Order Collection', child: Text('Order Collection')),
                    DropdownMenuItem(
                      value: 'Payment Collection',
                      child: Text('Payment Collection'),
                    ),
                    DropdownMenuItem(value: 'New Product Demo', child: Text('New Product Demo')),
                    DropdownMenuItem(
                      value: 'Complaint Resolution',
                      child: Text('Complaint Resolution'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _purpose = v ?? 'Follow-up'),
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Person Met',
                  hint: widget.customer.contactPerson,
                  controller: _meetingPersonCtrl,
                ),
                const SizedBox(height: 12),
                FsTextField(
                  label: 'Discussion Summary',
                  hint: 'Key takeaways from the visit...',
                  controller: _summaryCtrl,
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter summary' : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Order Expected?'),
                  value: _orderExpected,
                  activeTrackColor: AppColors.accent,
                  onChanged: (v) => setState(() => _orderExpected = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Issues Raised?'),
                  value: _issuesRaised,
                  activeTrackColor: AppColors.error,
                  onChanged: (v) => setState(() => _issuesRaised = v),
                ),
                const SizedBox(height: 16),
                FsButton(text: 'Save Visit Report', isLoading: _saving, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
