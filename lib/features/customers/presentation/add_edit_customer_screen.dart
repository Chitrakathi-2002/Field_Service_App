import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_dropdown_field.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_form_layout.dart';
import '../../../core/widgets/fs_text_field.dart';
import '../../../routing/app_router.dart';
import '../../admin/data/admin_tools_repository.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../team/presentation/assignee_field.dart';
import '../../tracking/application/location_tracker.dart';
import '../application/customers_provider.dart';
import '../data/customer_models.dart';

const _matchLabels = {
  'exact_mobile': 'same mobile number',
  'similar_name': 'similar name in this city',
  'nearby': 'premises within 50 m',
};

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
  late final TextEditingController _radiusCtrl;
  late String _segment;
  late String _risk;
  double? _lat;
  double? _lng;
  late String? _assigneeId;
  bool _saving = false;
  bool _locating = false;

  /// Possible duplicates of what is being typed, as the server reports them.
  List<Map<String, dynamic>> _matches = const [];
  bool _acknowledged = false;
  Timer? _debounce;
  int _checkSeq = 0;

  bool get _isEdit => widget.existing != null;
  bool get _blocked => _matches.any((m) => m['blocking'] == true);
  List<Map<String, dynamic>> get _warnings =>
      _matches.where((m) => m['blocking'] != true).toList();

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
    _radiusCtrl = TextEditingController(text: c?.geofenceRadiusM?.toString() ?? '');
    _segment = c?.segment ?? 'garment';
    _risk = c?.riskCategory ?? 'low';
    _lat = c?.latitude;
    _lng = c?.longitude;
    // A supervisor's new customer is their own unless they choose someone; an administrator
    // must choose, because administrators do not look after customers.
    final me = ref.read(authProvider).value;
    _assigneeId = c != null
        ? c.assignedUserId
        : me?.role == UserRole.salesSupervisor
        ? me?.id
        : null;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _companyCtrl.dispose();
    _contactCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _locationCtrl.dispose();
    _cityCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  void _scheduleCheck() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _checkDuplicates);
  }

  Future<void> _checkDuplicates() async {
    final seq = ++_checkSeq;
    try {
      final found = await ref.read(adminToolsRepositoryProvider).findDuplicates(
            mobile: _mobileCtrl.text,
            name: _companyCtrl.text,
            city: _cityCtrl.text,
            lat: _lat,
            lng: _lng,
            excludeId: widget.existing?.id,
          );
      if (!mounted || seq != _checkSeq) return;
      setState(() {
        final changed = !setEquals(
          found.map((m) => m['customer_id'] ?? m['match']).toSet(),
          _matches.map((m) => m['customer_id'] ?? m['match']).toSet(),
        );
        _matches = found;
        if (changed) _acknowledged = false;
      });
    } catch (_) {
      // The check is advisory; the server still blocks exact duplicates on save.
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final pos = await currentPositionOrNull(maxAge: const Duration(seconds: 30));
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (pos != null) {
        _lat = double.parse(pos.latitude.toStringAsFixed(6));
        _lng = double.parse(pos.longitude.toStringAsFixed(6));
      }
    });
    if (pos == null) {
      showFsSnackBar(
        context,
        'Could not get your location. Check that location is on and allowed.',
        kind: FsSnackKind.info,
      );
    } else {
      _checkDuplicates();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_blocked) {
      showFsError(
        context,
        const ApiException(message: 'This mobile number already belongs to a customer.'),
      );
      return;
    }
    final warnings = _warnings;
    if (warnings.isNotEmpty && !_acknowledged) {
      showFsError(
        context,
        const ApiException(
          message: 'Look at the possible duplicates below and confirm this is a new customer.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final radius = int.tryParse(_radiusCtrl.text.trim());
    final hadLocation = widget.existing?.hasLocation ?? false;
    final payload = {
      'company_name': _companyCtrl.text.trim(),
      'contact_person': _contactCtrl.text.trim(),
      'mobile': _mobileCtrl.text.trim(),
      if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
      'segment': _segment,
      'location': _locationCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'risk_category': _risk,
      if (_lat != null || hadLocation) 'latitude': _lat,
      if (_lng != null || hadLocation) 'longitude': _lng,
      if (radius != null || widget.existing?.geofenceRadiusM != null) 'geofence_radius_m': radius,
      if (_assigneeId != null && _assigneeId != widget.existing?.assignedUserId)
        'assigned_user_id': _assigneeId,
      if (!_isEdit && warnings.isNotEmpty)
        'acknowledged_duplicate_ids':
            warnings.map((m) => m['customer_id']).whereType<String>().toList(),
    };

    try {
      final repo = ref.read(customerRepositoryProvider);
      if (_isEdit) {
        await repo.updateCustomer(widget.existing!.id, payload);
        ref.invalidate(customerByIdProvider(widget.existing!.id));
      } else {
        await repo.createCustomer(payload);
      }
      ref.invalidate(customersListProvider);
      if (!mounted) return;
      showFsSnackBar(
        context,
        _isEdit ? 'Customer updated' : 'Customer added',
        kind: FsSnackKind.success,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        final dup = e is ApiException && e.code == 'CUSTOMER_DUPLICATE'
            ? (e.details?['duplicate'])
            : null;
        if (dup is Map<String, dynamic>) _matches = [dup];
      });
      showFsError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).value?.role ?? UserRole.fieldSalesExecutive;
    final isManager = role != UserRole.fieldSalesExecutive;
    final title = _isEdit ? 'Edit Customer' : 'Add Customer';
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FsFormRow(
          left: FsTextField(
            label: 'Company Name',
            hint: 'Apex Garments Pvt Ltd',
            controller: _companyCtrl,
            onChanged: (_) => _scheduleCheck(),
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
            onChanged: (_) => _scheduleCheck(),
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
            onChanged: (_) => _scheduleCheck(),
            validator: (v) => (v == null || v.trim().length < 2) ? 'Required' : null,
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        _PremisesLocation(
          lat: _lat,
          lng: _lng,
          locating: _locating,
          onCapture: _useCurrentLocation,
          onClear: () => setState(() {
            _lat = null;
            _lng = null;
          }),
        ),
        if (isManager) ...[
          const SizedBox(height: AppSpacing.md),
          AssigneeField(
            value: _assigneeId,
            currentName: widget.existing?.assignedUserName,
            onChanged: (id) => setState(() => _assigneeId = id),
          ),
          const SizedBox(height: AppSpacing.md),
          FsTextField(
            label: 'Visit radius in metres (optional)',
            hint: 'Company default',
            controller: _radiusCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            helperText: 'A visit is verified when the executive is within this distance (50–1000).',
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final n = int.tryParse(v.trim());
              return (n == null || n < 50 || n > 1000) ? 'Between 50 and 1000' : null;
            },
          ),
        ],
        if (_matches.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _DuplicatePanel(
            matches: _matches,
            blocked: _blocked,
            acknowledged: _acknowledged,
            onAcknowledge: (v) => setState(() => _acknowledged = v),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        FsFormActions(
          primary: FsButton(
            text: _isEdit ? 'Save Changes' : 'Create Customer',
            isLoading: _saving,
            onPressed: _blocked ? null : _submit,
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

class _PremisesLocation extends StatelessWidget {
  final double? lat;
  final double? lng;
  final bool locating;
  final VoidCallback onCapture;
  final VoidCallback onClear;

  const _PremisesLocation({
    required this.lat,
    required this.lng,
    required this.locating,
    required this.onCapture,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final has = lat != null && lng != null;
    final capture = TextButton.icon(
      onPressed: locating ? null : onCapture,
      icon: const Icon(Icons.my_location, size: 18),
      label: Text(locating ? 'Locating…' : 'Use current location'),
    );
    final compact = ScreenSize.of(context).isCompact;
    final row = Row(
      children: [
        Icon(
          has ? Icons.location_on : Icons.location_off_outlined,
          color: has ? AppColors.successDark : AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            has
                ? 'Premises pinned at ${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}'
                : 'No premises location. Pin it while standing at the premises so visits '
                    'here can be verified.',
            style: AppTextStyles.bodySecondary,
          ),
        ),
        if (has)
          IconButton(tooltip: 'Remove location', onPressed: onClear, icon: const Icon(Icons.close)),
        if (!compact) capture,
      ],
    );
    // On a phone the button gets its own line; beside it the text would wrap word by word.
    return compact
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [row, capture])
        : row;
  }
}

class _DuplicatePanel extends StatelessWidget {
  final List<Map<String, dynamic>> matches;
  final bool blocked;
  final bool acknowledged;
  final ValueChanged<bool> onAcknowledge;

  const _DuplicatePanel({
    required this.matches,
    required this.blocked,
    required this.acknowledged,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    final tone = blocked ? FsTone.danger : FsTone.warning;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: tone.background, borderRadius: AppRadius.mdAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(blocked ? Icons.block : Icons.warning_amber_rounded, color: tone.foreground),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  blocked
                      ? 'This customer already exists'
                      : 'Possible duplicate${matches.length == 1 ? '' : 's'}',
                  style: AppTextStyles.titleSmall.copyWith(color: tone.foreground),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final m in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                m['visible'] == true
                    ? '• ${m['company_name']}, ${m['city']} (${m['contact_person']})'
                        '${m['assigned_user_name'] != null ? ' — ${m['assigned_user_name']}' : ''}'
                        ': ${_matchLabels[m['match']] ?? m['match']}'
                    : '• ${m['message'] ?? 'Already registered in another team.'}',
                style: AppTextStyles.body,
              ),
            ),
          if (blocked)
            Text(
              'Use the existing record instead, or ask your supervisor to reassign it.',
              style: AppTextStyles.bodySecondary,
            )
          else
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: acknowledged,
              onChanged: (v) => onAcknowledge(v ?? false),
              title: Text(
                'I checked: this is a different business',
                style: AppTextStyles.label,
              ),
            ),
        ],
      ),
    );
  }
}
