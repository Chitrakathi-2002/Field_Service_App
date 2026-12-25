import 'package:flutter/material.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/theme/app_icon_size.dart';
import '../../../core/widgets/fs_badges.dart';
import '../data/work_report_repository.dart';

/// The rating of a finished day; for today and for leave, where the person is instead.
class WorkReportBadge extends StatelessWidget {
  final WorkReport report;

  const WorkReportBadge(this.report, {super.key});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (report.rating) {
      'good' => ('Good', FsTone.success),
      'ok' => ('OK', FsTone.info),
      'needs_attention' => ('Needs attention', FsTone.danger),
      _ => switch (report.dayStatus) {
        'on_duty' => ('On duty', FsTone.success),
        'present' => ('Checked out', FsTone.info),
        'leave' => ('On leave', FsTone.neutral),
        _ => ('Not checked in', FsTone.warning),
      },
    };
    return FsStatusBadge(label: label, tone: tone);
  }
}

/// `9:28 AM – 6:41 PM`, or null for a day without a check-in.
String? dutyHours(WorkReport report) {
  final from = report.checkInAt, to = report.checkOutAt;
  if (from == null) return null;
  final end = to != null
      ? DateFormats.time.format(to)
      : report.live
      ? 'now'
      : 'no check-out';
  return '${DateFormats.time.format(from)} – $end';
}

/// The day a page shows, with a step back and forward and a calendar.
class DayStepper extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDay;

  const DayStepper({super.key, required this.day, required this.today, required this.onDay});

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(today.year - 3, today.month, today.day),
      lastDate: today,
    );
    if (picked != null) onDay(picked);
  }

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(day, today);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous day',
          onPressed: () => onDay(DateUtils.addDaysToDate(day, -1)),
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(
          child: OutlinedButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.calendar_today_outlined, size: AppIconSize.sm),
            label: Text(
              isToday
                  ? 'Today, ${DateFormats.dayMonth.format(day)}'
                  : DateFormats.weekdayDay.format(day),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next day',
          onPressed: isToday ? null : () => onDay(DateUtils.addDaysToDate(day, 1)),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
