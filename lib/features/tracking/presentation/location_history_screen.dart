import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/network/json.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/fs_badges.dart';
import '../../../core/widgets/fs_card.dart';
import '../../../core/widgets/fs_map.dart';
import '../../../core/widgets/fs_page_parts.dart';
import '../../../core/widgets/fs_stat_tile.dart';
import '../../../core/widgets/fs_state_views.dart';
import '../../../core/widgets/main_shell_layout.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_models.dart';
import '../../team/data/team_repository.dart';
import '../data/tracking_repository.dart';

/// A person's duty day on a map: route, stops, visits and customer stays, plus gaps where no
/// location was received. Executives see their own days; supervisors their team's.
class LocationHistoryScreen extends ConsumerStatefulWidget {
  final String? userId;
  final DateTime? day;

  const LocationHistoryScreen({super.key, this.userId, this.day});

  @override
  ConsumerState<LocationHistoryScreen> createState() => _LocationHistoryScreenState();
}

class _LocationHistoryScreenState extends ConsumerState<LocationHistoryScreen> {
  String? _userId;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    _userId = widget.userId;
    final now = DateTime.now();
    _day = widget.day ?? DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked != null) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authProvider).value;
    final userId = _userId ?? me?.id;
    final canPickPeople = me != null && me.role != UserRole.fieldSalesExecutive;
    final dateLabel = DateFormat('EEE, d MMM yyyy').format(_day);

    return MainShellLayout(
      title: 'Location History',
      maxContentWidth: ContentWidth.dashboard,
      body: userId == null
          ? const SizedBox.shrink()
          : ListView(
              padding: fsListPadding(context),
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickDay,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(dateLabel),
                    ),
                    IconButton(
                      tooltip: 'Previous day',
                      onPressed: () =>
                          setState(() => _day = _day.subtract(const Duration(days: 1))),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      tooltip: 'Next day',
                      onPressed: DateUtils.isSameDay(_day, DateTime.now())
                          ? null
                          : () => setState(() => _day = _day.add(const Duration(days: 1))),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    if (canPickPeople)
                      _PersonPicker(
                        selected: userId,
                        myId: me.id,
                        onChanged: (id) => setState(() => _userId = id),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _DayView(userId: userId, day: _day),
              ],
            ),
    );
  }
}

class _PersonPicker extends ConsumerWidget {
  final String selected;
  final String myId;
  final ValueChanged<String> onChanged;

  const _PersonPicker({required this.selected, required this.myId, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(peopleProvider).value ?? const [];
    final options = {for (final p in people) p.id: p.name, myId: 'Me'};
    return FsFilterDropdown<String>(
      value: options.containsKey(selected) ? selected : myId,
      items: [
        for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _DayView extends ConsumerWidget {
  final String userId;
  final DateTime day;

  const _DayView({required this.userId, required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dayHistoryProvider((userId, day)));
    return FsAsyncView<DayHistory>(
      value: async,
      what: 'location history',
      onRetry: () => ref.invalidate(dayHistoryProvider((userId, day))),
      data: (h) => _DayContent(history: h),
    );
  }
}

class _DayContent extends StatelessWidget {
  final DayHistory history;

  const _DayContent({required this.history});

  @override
  Widget build(BuildContext context) {
    final h = history;
    final time = DateFormat('h:mm a');
    final route = [for (final p in h.points) p.$1];
    final visitPoints = [
      for (final v in h.visits)
        if (v['lat'] != null && v['lng'] != null)
          (LatLng(asDouble(v['lat']), asDouble(v['lng'])), v),
    ];
    final stopPoints = [
      for (final s in h.stops)
        if (s['lat'] != null && s['lng'] != null)
          (LatLng(asDouble(s['lat']), asDouble(s['lng'])), s),
    ];
    final fit = [...route, for (final v in visitPoints) v.$1];
    final duty = h.dutyMinutes;
    final size = ScreenSize.of(context);

    final tiles = [
      FsStatTile(
        icon: Icons.route_outlined,
        value: '${h.distanceKm.toStringAsFixed(1)} km',
        label: 'Distance',
        tone: FsTone.teal,
      ),
      FsStatTile(
        icon: Icons.schedule,
        value: duty == null ? '—' : '${duty ~/ 60} h ${duty % 60} m',
        label: 'On duty',
        tone: FsTone.info,
      ),
      FsStatTile(
        icon: Icons.storefront_outlined,
        value: '${h.minutesAtCustomers} min',
        label: 'At customers',
        tone: FsTone.success,
      ),
      FsStatTile(
        icon: Icons.place_outlined,
        value: '${h.visits.length}',
        label: 'Visits logged',
        tone: FsTone.brand,
      ),
    ];

    final timeline = <(DateTime?, Widget)>[
      for (final e in h.events)
        (
          asDateTime(e['entered_at']),
          _TimelineRow(
            icon: e['is_pass_by'] == true ? Icons.directions_walk : Icons.storefront_outlined,
            tone: e['is_mocked'] == true
                ? FsTone.danger
                : (e['is_pass_by'] == true ? FsTone.neutral : FsTone.success),
            title: e['customer_name']?.toString() ?? 'Customer',
            subtitle: [
              '${_t(time, e['entered_at'])} – ${_t(time, e['exited_at'], open: 'still there')}',
              if (e['dwell_seconds'] != null) '${asInt(e['dwell_seconds']) ~/ 60} min',
              if (e['is_pass_by'] == true) 'passed by',
              if (e['exit_estimated'] == true) 'exit estimated',
              if (e['is_mocked'] == true) 'mock location suspected',
            ].join(' • '),
          ),
        ),
      for (final v in h.visits)
        (
          // The visit's own clock time, so it sits between the stops of the day.
          asDateTime('${isoDate(h.date)}T${v['visit_time']}'),
          _TimelineRow(
            icon: Icons.assignment_turned_in_outlined,
            tone: v['verification_status'] == 'verified' ? FsTone.success : FsTone.warning,
            title: 'Visit: ${v['customer_name'] ?? ''}',
            subtitle:
                '${formatApiTime('${v['visit_time'] ?? ''}')} • '
                '${FsStatusBadge.humanize(v['verification_status']?.toString() ?? 'not checked')}',
          ),
        ),
      for (final g in h.gaps)
        (
          asDateTime(g['start']),
          _TimelineRow(
            icon: Icons.signal_cellular_connected_no_internet_0_bar,
            tone: FsTone.warning,
            title: 'No location',
            subtitle:
                '${_t(time, g['start'])} – ${_t(time, g['end'])}'
                '${g['reason'] != null ? ' • ${g['reason']}' : ''}',
          ),
        ),
    ]..sort((a, b) => (a.$1 ?? DateTime(2100)).compareTo(b.$1 ?? DateTime(2100)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          crossAxisCount: size.isCompact ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: size.isCompact ? 2.1 : 2.6,
          children: tiles,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (route.isEmpty && visitPoints.isEmpty)
          FsCard(
            child: Text(
              h.pingCount == 0
                  ? 'No location was shared on this day.'
                  : 'Location was received but none of it was accurate enough to draw.',
              style: AppTextStyles.bodySecondary,
            ),
          )
        else ...[
          FsMap(
            height: size.isCompact ? 300 : 420,
            fitPoints: fit,
            layers: [
              if (route.length >= 2)
                PolylineLayer(
                  polylines: [Polyline(points: route, strokeWidth: 4, color: AppColors.teal)],
                ),
              MarkerLayer(
                markers: [
                  for (final (p, s) in stopPoints)
                    Marker(
                      point: p,
                      width: 30,
                      height: 30,
                      child: FsMapPin(
                        icon: Icons.pause,
                        tone: FsTone.warning,
                        tooltip: 'Stop ${s['minutes'] ?? ''} min '
                            '${s['customer_name'] ?? ''}'.trim(),
                      ),
                    ),
                  for (final (p, v) in visitPoints)
                    Marker(
                      point: p,
                      width: 30,
                      height: 30,
                      child: FsMapPin(
                        icon: Icons.storefront,
                        tone: v['verification_status'] == 'verified'
                            ? FsTone.success
                            : FsTone.danger,
                        tooltip: v['customer_name']?.toString(),
                      ),
                    ),
                  if (route.isNotEmpty) ...[
                    Marker(
                      point: route.first,
                      width: 30,
                      height: 30,
                      child: const FsMapPin(icon: Icons.play_arrow, tone: FsTone.info),
                    ),
                    Marker(
                      point: route.last,
                      width: 30,
                      height: 30,
                      child: const FsMapPin(icon: Icons.flag, tone: FsTone.brand),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const FsMapLegend(
            entries: [
              (Icons.play_arrow, FsTone.info, 'Start'),
              (Icons.flag, FsTone.brand, 'Last fix'),
              (Icons.pause, FsTone.warning, 'Stop'),
              (Icons.storefront, FsTone.success, 'Verified visit'),
              (Icons.storefront, FsTone.danger, 'Unverified visit'),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const FsSectionHeader('Timeline'),
        if (timeline.isEmpty)
          Text('Nothing recorded on this day.', style: AppTextStyles.bodySecondary)
        else
          for (final (_, row) in timeline) row,
      ],
    );
  }

  static String _t(DateFormat f, Object? iso, {String open = '—'}) {
    final d = asDateTime(iso);
    return d == null ? open : f.format(d);
  }
}

class _TimelineRow extends StatelessWidget {
  final IconData icon;
  final FsTone tone;
  final String title;
  final String subtitle;

  const _TimelineRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FsIconBadge(icon: icon, tone: tone, size: 34),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleSmall),
                Text(subtitle, style: AppTextStyles.bodySecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
