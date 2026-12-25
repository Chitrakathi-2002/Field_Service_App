// Automatic work reports: which reports are asked for, what a report shows, and the review.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/errors/api_exception.dart';

import '../support/fake_app.dart';

const _list = '/work-reports';

void main() {
  testWidgets('a manager sees one day, today first, and can go back', (tester) async {
    final api = await openApp(tester, user: supervisor, route: _list);
    expect(find.text('Today, 22 Dec'), findsOneWidget);
    expect(find.text('Not checked in (0)'), findsOneWidget);
    expect(api.reads, contains('$_list {"date":"2026-12-22","page":1,"page_size":15}'));

    await tester.tapTip('Previous day');
    expect(find.text('Mon, 21 Dec 2026'), findsOneWidget);
    expect(api.reads, contains('$_list/summary {"date":"2026-12-21"}'));
    await tester.tapText('Needs attention (1)');
    expect(
      api.reads.last,
      '$_list {"date":"2026-12-21","rating":"needs_attention","page":1,"page_size":15}',
    );
    await tester.enterText(find.byType(TextField).first, 'vik');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.reads.last, contains('"rating":"needs_attention","search":"vik"'));

    // Today has no ratings, so that filter does not come along; the search does.
    await tester.tapTip('Next day');
    expect(
      api.reads,
      contains('$_list {"date":"2026-12-22","search":"vik","page":1,"page_size":15}'),
    );
    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right).first,
    );
    expect(next.onPressed, isNull, reason: 'there is nothing after today');
  });

  testWidgets('the morning message opens the list of that day', (tester) async {
    await openApp(
      tester,
      user: supervisor,
      route: '/notifications',
      answers: {
        '/notifications': [
          {
            'id': 'n9',
            'category': 'work_reports',
            'title': 'Work reports for 21 Dec: 1 needs attention',
            'body': '3 executives, 1 on leave.',
            'route': '/work-reports?date=2026-12-21',
          },
        ],
      },
    );
    await tester.tapText('Work reports for 21 Dec: 1 needs attention');
    expect(find.text('Mon, 21 Dec 2026'), findsOneWidget);
    expect(find.text('Vikram Patil'), findsOneWidget);
  });

  testWidgets('an administrator can choose a team', (tester) async {
    final api = await openApp(tester, user: admin, route: _list);
    await tester.tapText('All teams');
    await tester.tapText('Beta');
    expect(
      api.reads,
      contains('$_list {"date":"2026-12-22","team_id":"t2","page":1,"page_size":15}'),
    );
    expect(api.reads, contains('$_list/summary {"date":"2026-12-22","team_id":"t2"}'));
  });

  testWidgets('a report shows why it has its rating and what was recorded', (tester) async {
    await openApp(
      tester,
      size: const Size(390, 2600),
      user: supervisor,
      route: '$_list?date=2026-12-21',
    );
    await tester.tapText('Vikram Patil');
    for (final text in [
      'Did not check out',
      '1 of 2 follow-ups not done',
      '42.6 km',
      'Visits (goal 3)',
      'Visits (3)',
      '10:05 AM • Order follow-up • Completed • GPS verified • 25 min there',
      '11:20 AM • Payment • Completed • 1.4 km away',
      '3:00 PM • New shade card • Pending • Customer has no saved location',
      "4:30 PM • INV-0002 • Collected on Neha Pawar's invoice, counted there",
      'Payment • Collect the balance • 5:00 PM • Not done',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      find.textContaining('Complaints ('),
      findsNothing,
      reason: 'empty sections are left out',
    );
    await tester.tapText('View route');
    expect(find.text('Location History'), findsOneWidget);
  });

  testWidgets('a supervisor reviews with a remark', (tester) async {
    final api = await openApp(
      tester,
      size: const Size(390, 2600),
      user: supervisor,
      route: '$_list/u-exec/day/2026-12-21',
    );
    await tester.fill('Your remark (optional)', ' Please check out ');
    await tester.tapText('Mark as reviewed');
    expect(api.changes, ['POST $_list/w1/review {"note":"Please check out"}']);
    expect(find.text('Marked as reviewed'), findsOneWidget);
  });

  testWidgets('an executive sees their own days and the remark, not the review box', (
    tester,
  ) async {
    final api = await openApp(
      tester,
      size: const Size(390, 2600),
      user: executive,
      route: _list,
      answers: {
        '$_list/u-exec/day/2026-12-21': workReportJson(const {
          'reviewed_at': '2026-12-22T09:00:00',
          'reviewed_by_name': 'Anita Kulkarni',
          'review_note': 'Please check out in the evening.',
          'revision': 2,
          'changed_after_review': true,
          'changed_at': '2026-12-22T09:20:00',
        }),
      },
    );
    expect(find.text('My Work Report'), findsWidgets);
    expect(find.text('Today so far'), findsOneWidget);
    expect(api.reads, contains('$_list {"user_id":"u-exec","page":1,"page_size":15}'));
    await tester.tapOn(find.text('Mon, 21 Dec 2026').first);
    expect(find.text('Remark from Anita Kulkarni'), findsOneWidget);
    expect(find.text('Please check out in the evening.'), findsOneWidget);
    expect(find.textContaining('Changed after the review on 22 Dec, 9:20 AM'), findsOneWidget);
    expect(find.text('Mark as reviewed'), findsNothing);
    expect(find.text('Save again'), findsNothing);
  });

  testWidgets('today is live: no rating, no review', (tester) async {
    await openApp(tester, user: supervisor, route: '$_list/u-exec/day/2026-12-22');
    expect(find.text('On duty'), findsNWidgets(2)); // the badge and the hours
    expect(find.text('Alpha • 9:20 AM – now'), findsOneWidget);
    expect(find.text('After check-out'), findsOneWidget);
    expect(find.text('The day is not over. The rating comes tonight.'), findsOneWidget);
    expect(find.text('Mark as reviewed'), findsNothing);
  });

  testWidgets('a day without a report says so, and errors are shown', (tester) async {
    await openApp(
      tester,
      user: supervisor,
      route: '$_list/u-exec/day/2026-12-20',
      answers: {
        '$_list/u-exec/day/2026-12-20': const ApiException(
          message: 'There is no report for this day',
          code: 'WORK_REPORT_NOT_FOUND',
          statusCode: 404,
        ),
        '$_list/u-exec/day/2026-12-19': const ApiException(
          message: 'Access denied',
          code: 'IDOR_DENIED',
          statusCode: 403,
        ),
      },
    );
    expect(find.text('No report for this day'), findsOneWidget);
    await tester.tapTip('Previous day');
    expect(find.text('Access denied'), findsOneWidget);
  });

  testWidgets('My Team leads to the reports of an executive', (tester) async {
    final api = await openApp(tester, user: supervisor, route: '/my-team');
    await tester.tapText('Anita Kulkarni'); // a supervisor has no reports
    expect(find.text('My Team'), findsWidgets);
    await tester.tapText('Vikram Patil');
    expect(find.text('Vikram Patil today'), findsOneWidget);
    expect(api.reads, contains('$_list {"user_id":"u-exec","page":1,"page_size":15}'));
  });

  testWidgets('the dashboard card is for managers', (tester) async {
    await openApp(tester, user: supervisor, route: '/dashboard');
    expect(find.text('3 executives, 1 needs attention'), findsOneWidget);
    await tester.tapText('Work reports for 21 Dec');
    expect(find.text('Mon, 21 Dec 2026'), findsOneWidget);
  });

  testWidgets('an executive has no dashboard card', (tester) async {
    final api = await openApp(tester, user: executive, route: '/dashboard');
    expect(find.textContaining('Work reports for'), findsNothing);
    expect(api.reads.where((r) => r.contains('/work-reports')), isEmpty);
  });
}
