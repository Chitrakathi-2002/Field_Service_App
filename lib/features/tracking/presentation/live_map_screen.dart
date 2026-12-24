import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_list_card.dart';
import '../../../core/widgets/fs_map.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_pager.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../../routing/app_routes.dart';
import '../data/tracking_repository.dart';

/// Where checked-in team members are now (supervisors and administrators). Each opening is
/// recorded in the audit trail. Refreshes every two minutes.
class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({super.key});

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted) ref.invalidate(liveLocationsProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static FsTone _freshness(DateTime? at) {
    if (at == null) return FsTone.neutral;
    final age = DateTime.now().difference(at);
    if (age.inMinutes <= 15) return FsTone.success;
    if (age.inMinutes <= 60) return FsTone.warning;
    return FsTone.danger;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(liveLocationsProvider);
    final time = DateFormats.time;
    return MainShellLayout(
      title: 'Team Live Map',
      maxContentWidth: ContentWidth.dashboard,
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => ref.invalidate(liveLocationsProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: FsAsyncView<List<LivePosition>>(
        value: async,
        what: 'team locations',
        onRetry: () => ref.invalidate(liveLocationsProvider),
        isEmpty: (list) => list.isEmpty,
        empty: const FsScrollableFill(
          child: FsEmptyState(
            icon: Icons.location_off_outlined,
            title: 'Nobody is on duty right now',
            message: 'Team members appear here between check-in and check-out.',
          ),
        ),
        data: (people) {
          final located = people.where((p) => p.point != null).toList();
          return ListView(
            padding: fsListPadding(context),
            children: [
              FsMap(
                height: ScreenSize.of(context).isCompact ? 320 : 460,
                fitPoints: [for (final p in located) p.point!],
                layers: [
                  MarkerLayer(
                    markers: [
                      for (final p in located)
                        Marker(
                          point: p.point!,
                          width: 34,
                          height: 34,
                          child: GestureDetector(
                            onTap: () =>
                                context.push(AppRoutes.locationHistoryFor(userId: p.userId)),
                            child: FsMapPin(
                              icon: Icons.person,
                              tone: _freshness(p.recordedAt),
                              tooltip: p.name,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              const FsMapLegend(
                entries: [
                  (Icons.person, FsTone.success, 'Updated in the last 15 min'),
                  (Icons.person, FsTone.warning, '15–60 min ago'),
                  (Icons.person, FsTone.danger, 'Over an hour ago'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FsSectionHeader('On duty (${people.length})'),
              FsLocalPages<LivePosition>(
                items: people,
                builder: (_, shown) => Column(
                  children: [
                    for (final p in shown)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: FsListCard(
                          onTap: () => context.push(AppRoutes.locationHistoryFor(userId: p.userId)),
                          leading: FsIconBadge(
                            icon: Icons.person_outline,
                            tone: _freshness(p.recordedAt),
                          ),
                          title: p.name,
                          subtitle: p.point == null
                              ? 'Checked in, no location yet'
                              : 'Last seen ${time.format(p.recordedAt!)}'
                                    '${p.accuracyM != null ? ' (±${p.accuracyM!.round()} m)' : ''}',
                          trailing: p.batteryPct == null
                              ? null
                              : Text('${p.batteryPct}%', style: AppTextStyles.caption),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
