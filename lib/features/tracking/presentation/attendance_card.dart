import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_button.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_feedback.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../routing/app_router.dart';
import '../application/location_tracker.dart';
import '../data/tracking_repository.dart';

/// Check-in / check-out with an explicit location-sharing choice, on the dashboard.
class AttendanceCard extends ConsumerStatefulWidget {
  const AttendanceCard({super.key});

  @override
  ConsumerState<AttendanceCard> createState() => _AttendanceCardState();
}

class _AttendanceCardState extends ConsumerState<AttendanceCard> {
  bool _busy = false;

  TrackingRepository get _repo => ref.read(trackingRepositoryProvider);

  Future<void> _refresh() async {
    ref.invalidate(trackingStatusProvider);
    final status = await ref.read(trackingStatusProvider.future);
    await _syncTracker(status);
  }

  /// Resumes sharing after an app restart, and stops it when the server says so.
  Future<void> _syncTracker(TrackingStatus status) async {
    final tracker = ref.read(locationTrackerProvider.notifier);
    final running = ref.read(locationTrackerProvider).running;
    if (status.trackingAllowed && !running) {
      await tracker.start(status);
    } else if (!status.trackingAllowed && tracker.isActive) {
      await tracker.stop();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _refresh();
    } catch (e) {
      if (mounted) showFsError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkIn(TrackingStatus status) async {
    var share = status.consentGranted;
    if (!share) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (_) => _ConsentDialog(policyVersion: status.policyVersion),
      );
      if (choice == null || !mounted) return; // cancelled
      share = choice;
    }
    await _run(() async {
      if (share && !status.consentGranted) {
        await _repo.setConsent(granted: true, policyVersion: status.policyVersion);
      }
      final allowed = share && await ref.read(locationTrackerProvider.notifier).askPermissions();
      // Without consent no location is read or sent, not even once for the check-in.
      final pos = allowed ? await currentPositionOrNull() : null;
      await _repo.checkIn(lat: pos?.latitude, lng: pos?.longitude, accuracyM: pos?.accuracy);
      if (mounted) {
        showFsSnackBar(
          context,
          allowed
              ? 'Checked in. Location sharing is on.'
              : share
              ? 'Checked in, but your location is not shared yet.'
              : 'Checked in without location sharing.',
          kind: FsSnackKind.success,
        );
      }
    });
  }

  Future<void> _checkOut(TrackingStatus status) async {
    final ok = await confirmFsAction(
      context,
      title: 'Check out?',
      message: 'This ends your working day and stops location sharing.',
      confirmLabel: 'Check out',
    );
    if (!ok) return;
    await _run(() async {
      await ref.read(locationTrackerProvider.notifier).stop();
      final pos = status.consentGranted ? await currentPositionOrNull() : null;
      await _repo.checkOut(lat: pos?.latitude, lng: pos?.longitude);
    });
  }

  Future<void> _withdraw(TrackingStatus status) async {
    final ok = await confirmFsAction(
      context,
      title: 'Stop sharing location?',
      message:
          'Your supervisor will no longer see where you are, and visits will not be '
          'GPS-verified automatically. You stay checked in.',
      confirmLabel: 'Stop sharing',
      destructive: true,
    );
    if (!ok) return;
    await _run(() async {
      await ref.read(locationTrackerProvider.notifier).stop();
      await _repo.setConsent(granted: false, policyVersion: status.policyVersion);
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(trackingStatusProvider);
    final tracker = ref.watch(locationTrackerProvider);
    ref.listen(trackingStatusProvider, (_, next) {
      final status = next.value;
      if (status != null) _syncTracker(status);
    });
    final time = DateFormat('h:mm a');

    return FsCard(
      child: async.when(
        loading: () => const SizedBox(height: 96, child: Center(child: FsSkeletonBox(height: 72))),
        error: (e, _) => Row(
          children: [
            const FsIconBadge(icon: Icons.badge_outlined, tone: FsTone.danger),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(describeError(e), style: AppTextStyles.bodySecondary)),
            TextButton(onPressed: _refresh, child: const Text('Retry')),
          ],
        ),
        data: (status) {
          final a = status.attendance;
          final List<Widget> rows;
          if (a != null && a.onLeave) {
            rows = [
              _header(Icons.beach_access_outlined, FsTone.info, 'On leave today', a.note),
            ];
          } else if (a == null || a.checkInAt == null) {
            rows = [
              _header(
                Icons.login,
                FsTone.warning,
                'Not checked in',
                'Check in when you start work. Location is shared only while you are on '
                    'duty, and only if you agree.',
              ),
              const SizedBox(height: AppSpacing.md),
              FsButton(
                text: 'Check in',
                icon: Icons.login,
                isLoading: _busy,
                onPressed: () => _checkIn(status),
              ),
            ];
          } else if (a.checkOutAt != null) {
            final worked = a.workedMinutes ?? 0;
            rows = [
              _header(
                Icons.check_circle_outline,
                FsTone.success,
                'Day complete',
                '${time.format(a.checkInAt!)} – ${time.format(a.checkOutAt!)} '
                    '(${worked ~/ 60} h ${worked % 60} min)',
              ),
              const SizedBox(height: AppSpacing.sm),
              _routeLink(),
            ];
          } else {
            rows = [
              _header(
                Icons.badge_outlined,
                FsTone.success,
                'On duty since ${time.format(a.checkInAt!)}',
                null,
                trailing: a.lateMinutes > 0
                    ? FsStatusBadge(label: '${formatMinutes(a.lateMinutes)} late', tone: FsTone.warning)
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              _sharingLine(status, tracker),
              if (tracker.arrival != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _ArrivalBanner(
                  arrival: tracker.arrival!,
                  onDismiss: () => ref.read(locationTrackerProvider.notifier).dismissArrival(),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: _routeLink()),
                  const SizedBox(width: AppSpacing.sm),
                  FsButton(
                    text: 'Check out',
                    icon: Icons.logout,
                    width: 150,
                    type: FsButtonType.secondary,
                    isLoading: _busy,
                    onPressed: () => _checkOut(status),
                  ),
                ],
              ),
            ];
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
        },
      ),
    );
  }

  Widget _header(IconData icon, FsTone tone, String title, String? subtitle, {Widget? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FsIconBadge(icon: icon, tone: tone),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.titleSmall),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(subtitle, style: AppTextStyles.bodySecondary),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _sharingLine(TrackingStatus status, TrackerState tracker) {
    if (!status.consentGranted) {
      return Row(
        children: [
          const Icon(Icons.location_off_outlined, size: 18),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text('Location sharing is off', style: AppTextStyles.bodySecondary)),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await _repo.setConsent(granted: true, policyVersion: status.policyVersion);
                  }),
            child: const Text('Turn on'),
          ),
        ],
      );
    }
    final String text;
    if (tracker.problem != null) {
      text = tracker.problem!;
    } else if (!tracker.running) {
      text = 'Starting location sharing…';
    } else {
      final last = tracker.lastUploadAt;
      text = [
        'Sharing location',
        if (tracker.pending > 0) '${tracker.pending} waiting to upload',
        if (last != null) 'synced ${DateFormat('h:mm a').format(last)}',
      ].join(' • ');
    }
    return Row(
      children: [
        Icon(
          tracker.problem != null ? Icons.error_outline : Icons.my_location,
          size: 18,
          color: (tracker.problem != null ? FsTone.danger : FsTone.success).foreground,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: AppTextStyles.bodySecondary)),
        if (tracker.needsPermission && !kIsWeb)
          TextButton(
            onPressed: ref.read(locationTrackerProvider.notifier).allowLocation,
            child: const Text('Allow'),
          )
        else
          TextButton(
            onPressed: _busy ? null : () => _withdraw(status),
            child: const Text('Stop sharing'),
          ),
      ],
    );
  }

  Widget _routeLink() => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: () => context.push('/location-history'),
      icon: const Icon(Icons.timeline),
      label: const Text('My route today'),
    ),
  );
}

class _ArrivalBanner extends StatelessWidget {
  final Map<String, dynamic> arrival;
  final VoidCallback onDismiss;

  const _ArrivalBanner({required this.arrival, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final name = arrival['customer_name']?.toString() ?? 'a customer';
    final id = arrival['customer_id']?.toString();
    return FsCard.flat(
      backgroundColor: FsTone.info.background,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Icon(Icons.storefront_outlined, color: FsTone.info.foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text('You are at $name. Log the visit?', style: AppTextStyles.body)),
          if (id != null)
            TextButton(
              onPressed: () {
                onDismiss();
                context.push(AppRoutes.logVisit(id));
              },
              child: const Text('Log visit'),
            ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

/// Plain-language consent. Returns true (share), false (check in without sharing) or null.
class _ConsentDialog extends StatelessWidget {
  final String policyVersion;

  const _ConsentDialog({required this.policyVersion});

  @override
  Widget build(BuildContext context) {
    const points = [
      'Only between check-in and check-out. Never after you check out.',
      'Used to verify customer visits, record your route and show your supervisor where '
          'the team is during the day.',
      'You can stop sharing at any time from this card.',
      'Raw location points are deleted after the retention period set by your company.',
    ];
    return AlertDialog(
      title: const Text('Share your location while on duty?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final p in points)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 18),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(p, style: AppTextStyles.body)),
                  ],
                ),
              ),
            Text('Location policy version $policyVersion', style: AppTextStyles.caption),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Check in without sharing'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Agree and check in'),
        ),
      ],
    );
  }
}
