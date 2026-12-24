import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../auth/application/auth_notifier.dart';
import '../../customers/data/customer_models.dart';
import '../../customers/presentation/customer_picker_field.dart';
import '../../products/data/product_repository.dart';
import '../data/complaint_repository.dart';

final _stamp = DateFormat('d MMM yyyy, h:mm a');

const _types = ['thread_breakage', 'colour_variation', 'oil_leakage', 'label_mismatch'];
const _statuses = ['logged', 'investigating', 'resolved', 'closed'];

FsTone complaintTone(String status) => switch (status) {
  'resolved' || 'closed' => FsTone.success,
  'investigating' => FsTone.info,
  _ => FsTone.warning,
};

/// Logs a complaint about a product a customer received.
class NewComplaintDialog extends ConsumerStatefulWidget {
  const NewComplaintDialog({super.key});

  @override
  ConsumerState<NewComplaintDialog> createState() => _NewComplaintDialogState();
}

class _NewComplaintDialogState extends ConsumerState<NewComplaintDialog> {
  final _formKey = GlobalKey<FormState>();
  final _batchCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  CustomerModel? _customer;
  String? _sku;
  String _type = _types.first;
  bool _saving = false;

  @override
  void dispose() {
    _batchCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final created = await ref
          .read(complaintRepositoryProvider)
          .createComplaint(
            customerId: _customer!.id,
            productSku: _sku!,
            batchNumber: _batchCtrl.text.trim(),
            type: _type,
            description: _descriptionCtrl.text.trim(),
          );
      ref.invalidate(complaintsListProvider);
      if (!mounted) return;
      showFsSnackBar(
        context,
        'Complaint ${created.complaintNumber} logged',
        kind: FsSnackKind.success,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return AlertDialog(
      title: const Text('Log Complaint'),
      content: FsDialogForm(
        formKey: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomerPickerField(value: _customer, onChanged: (c) => _customer = c),
            const SizedBox(height: AppSpacing.md),
            products.when(
              skipLoadingOnRefresh: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(productsProvider),
                child: const Text("Couldn't load products. Try again"),
              ),
              data: (all) => FsDropdownField<String>(
                label: 'Product',
                value: _sku,
                items: [
                  for (final p in all)
                    DropdownMenuItem(
                      value: p.sku,
                      child: Text('${p.name} (${p.sku})', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => _sku = v,
                validator: (v) => v == null ? 'Choose a product' : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FsTextField(
              label: 'Batch number',
              hint: 'B-2026-041',
              controller: _batchCtrl,
              validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Enter the batch number' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            FsDropdownField<String>(
              label: 'Problem',
              value: _type,
              items: [
                for (final t in _types)
                  DropdownMenuItem(value: t, child: Text(FsStatusBadge.humanize(t))),
              ],
              onChanged: (v) => _type = v ?? _type,
            ),
            const SizedBox(height: AppSpacing.md),
            FsTextField(
              label: 'Description',
              hint: 'What went wrong, and how much stock is affected',
              controller: _descriptionCtrl,
              maxLines: 3,
              validator: (v) =>
                  (v?.trim().length ?? 0) < 5 ? 'Describe the problem in a few words' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        SizedBox(
          width: 110,
          child: FsButton(
            text: 'Submit',
            isLoading: _saving,
            onPressed: products.hasValue ? _submit : null,
          ),
        ),
      ],
    );
  }
}

/// Details, comments and progress of one complaint.
class ComplaintDialog extends ConsumerStatefulWidget {
  final ComplaintModel complaint;

  const ComplaintDialog({super.key, required this.complaint});

  @override
  ConsumerState<ComplaintDialog> createState() => _ComplaintDialogState();
}

class _ComplaintDialogState extends ConsumerState<ComplaintDialog> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  late final _notesCtrl = TextEditingController(text: widget.complaint.resolutionNotes ?? '');
  late final _comments = [...widget.complaint.comments];
  late String _status = widget.complaint.status;
  late bool _escalated = widget.complaint.isEscalated;
  bool _saving = false;
  bool _commenting = false;

  bool get _isDone => _status == 'resolved' || _status == 'closed';

  @override
  void dispose() {
    _commentCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _comment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _commenting = true);
    try {
      await ref.read(complaintRepositoryProvider).addComment(widget.complaint.id, text);
      ref.invalidate(complaintsListProvider);
      if (!mounted) return;
      setState(() {
        _comments.add(
          ComplaintCommentModel(
            userName: ref.read(authProvider).value?.name,
            comment: text,
            createdAt: DateTime.now(),
          ),
        );
        _commentCtrl.clear();
      });
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _commenting = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(complaintRepositoryProvider)
          .updateStatus(
            widget.complaint.id,
            _status,
            isEscalated: _escalated == widget.complaint.isEscalated ? null : _escalated,
            resolutionNotes: _isDone ? _notesCtrl.text.trim() : null,
          );
      ref.invalidate(complaintsListProvider);
      if (!mounted) return;
      showFsSnackBar(
        context,
        '${widget.complaint.complaintNumber} updated',
        kind: FsSnackKind.success,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.complaint;
    return AlertDialog(
      title: Text(c.complaintNumber),
      content: FsDialogForm(
        formKey: _formKey,
        maxWidth: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(c.customerName ?? '', style: AppTextStyles.titleSmall),
            Text(
              [
                FsStatusBadge.humanize(c.complaintType),
                c.productSku,
                'Batch ${c.batchNumber}',
              ].join(' • '),
              style: AppTextStyles.bodySecondary,
            ),
            Text(
              [
                if (c.userName != null) 'Logged by ${c.userName}',
                if (c.createdAt != null) _stamp.format(c.createdAt!),
              ].join(' • '),
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(c.description, style: AppTextStyles.body),
            const Divider(height: AppSpacing.xxl),
            FsDropdownField<String>(
              label: 'Status',
              value: _status,
              items: [
                for (final s in _statuses)
                  DropdownMenuItem(value: s, child: Text(FsStatusBadge.humanize(s))),
              ],
              onChanged: (v) => setState(() => _status = v ?? _status),
            ),
            if (_isDone) ...[
              const SizedBox(height: AppSpacing.md),
              FsTextField(
                label: 'Resolution',
                hint: 'What was done for the customer',
                controller: _notesCtrl,
                maxLines: 2,
                validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Say how it was resolved' : null,
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Escalated'),
              subtitle: const Text('Marks the complaint as needing urgent attention'),
              value: _escalated,
              onChanged: (v) => setState(() => _escalated = v),
            ),
            const Divider(height: AppSpacing.xxl),
            const Text('Comments', style: AppTextStyles.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            if (_comments.isEmpty)
              const Text('No comments yet.', style: AppTextStyles.bodySecondary),
            for (final comment in _comments)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(comment.comment, style: AppTextStyles.body),
                    Text(
                      [
                        ?comment.userName,
                        if (comment.createdAt != null) _stamp.format(comment.createdAt!),
                      ].join(' • '),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            FsTextField(label: 'Add a comment', controller: _commentCtrl, maxLines: 2),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _commenting ? null : _comment,
                child: Text(_commenting ? 'Posting…' : 'Post comment'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        SizedBox(
          width: 130,
          child: FsButton(text: 'Save status', isLoading: _saving, onPressed: _save),
        ),
      ],
    );
  }
}
