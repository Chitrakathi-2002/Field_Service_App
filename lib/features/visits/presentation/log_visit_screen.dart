import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_router.dart';
import '../../customers/data/customer_models.dart';
import '../../tracking/application/location_tracker.dart';
import '../../tracking/data/tracking_repository.dart';
import '../data/visit_repository.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  final CustomerModel customer;
  final bool asDialog;

  const LogVisitScreen({super.key, required this.customer, this.asDialog = false});

  /// Opens as a modal popup on tablet/desktop and a full page on compact phones.
  static Future<bool?> open(BuildContext context, CustomerModel customer) {
    if (ScreenSize.of(context).isCompact) {
      return context.push<bool>(AppRoutes.logVisit(customer.id), extra: customer);
    }
    return showDialog<bool>(
      context: context,
      builder: (_) => LogVisitScreen(customer: customer, asDialog: true),
    );
  }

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
      final position = await _dutyPosition();
      await ref.read(visitRepositoryProvider).createVisit({
        if (position != null) ...{
          'location_lat': position.latitude,
          'location_lng': position.longitude,
          'location_accuracy_m': position.accuracy,
          'is_mocked': position.isMocked,
        },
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
      if (!mounted) return;
      showFsSnackBar(context, 'Visit saved', kind: FsSnackKind.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  /// Where the visit is logged, so it can be verified against the customer's premises. Only
  /// for people who agreed to share their location; a visit without it is still saved.
  Future<Position?> _dutyPosition() async {
    try {
      final status = await ref.read(trackingStatusProvider.future);
      return status.consentGranted ? await currentPositionOrNull() : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = 'Log Visit • ${widget.customer.companyName}';
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsFormRow(
          left: FsDropdownField<String>(
            label: 'Visit Purpose',
            value: _purpose,
            items: const [
              DropdownMenuItem(value: 'Follow-up', child: Text('Follow-up')),
              DropdownMenuItem(value: 'Order Collection', child: Text('Order Collection')),
              DropdownMenuItem(value: 'Payment Collection', child: Text('Payment Collection')),
              DropdownMenuItem(value: 'New Product Demo', child: Text('New Product Demo')),
              DropdownMenuItem(value: 'Complaint Resolution', child: Text('Complaint Resolution')),
            ],
            onChanged: (v) => setState(() => _purpose = v ?? 'Follow-up'),
          ),
          right: FsTextField(
            label: 'Person Met',
            hint: widget.customer.contactPerson,
            controller: _meetingPersonCtrl,
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        FsTextField(
          label: 'Discussion Summary',
          hint: 'Key takeaways from the visit...',
          controller: _summaryCtrl,
          maxLines: 3,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter summary' : null,
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        FsFormRow(
          left: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Order Expected?'),
            value: _orderExpected,
            activeTrackColor: AppColors.accent,
            onChanged: (v) => setState(() => _orderExpected = v),
          ),
          right: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Issues Raised?'),
            value: _issuesRaised,
            activeTrackColor: AppColors.error,
            onChanged: (v) => setState(() => _issuesRaised = v),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FsFormActions(
          primary: FsButton(text: 'Save Visit Report', isLoading: _saving, onPressed: _submit),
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
