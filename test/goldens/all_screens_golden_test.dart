// Screenshots of every screen on a phone and a desktop window, on fixed data. Rendered on
// Windows; see key_screens_golden_test.dart. The Targets screen is left out: it shows the
// current month.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/features/auth/data/auth_models.dart';

import '../support/fake_app.dart';

typedef _Case = ({
  String name,
  UserProfile? user,
  String route,
  double height,
  Map<String, Object?> answers,
  String? tap,
});

_Case _c(
  String name,
  UserProfile? user,
  String route, {
  double height = 1000,
  Map<String, Object?> answers = const {},
  String? tap,
}) => (name: name, user: user, route: route, height: height, answers: answers, tap: tap);

final _cases = [
  _c('welcome', null, '/welcome'),
  _c('login', null, '/login'),
  _c('register', null, '/register'),
  _c('forgot_password', null, '/forgot-password'),
  _c('reset_password', null, '/reset-password'),
  _c('dashboard_off_duty', executive, '/dashboard', height: 1400),
  for (final day in ['on', 'done', 'leave'])
    _c(
      'dashboard_$day',
      executive,
      '/dashboard',
      height: 1400,
      answers: {'/tracking/status': trackingJson(day)},
    ),
  _c('dashboard_admin', admin, '/dashboard', height: 1700),
  _c('customers', supervisor, '/customers'),
  _c('customer', supervisor, '/customers/c1'),
  _c('customer_new', supervisor, '/customers/new', height: 1300),
  _c('customer_edit', supervisor, '/customers/c1/edit', height: 1300),
  _c('customer_visit', executive, '/customers/c1/visit'),
  _c('visits', executive, '/visits'),
  _c('leads', supervisor, '/leads'),
  _c('invoices', executive, '/invoices'),
  _c('payments', executive, '/payments'),
  _c('expenses_own', executive, '/expenses'),
  _c('expenses_review', supervisor, '/expenses', height: 1200),
  _c('complaints', executive, '/complaints'),
  _c('notifications', executive, '/notifications'),
  _c(
    'location_history',
    executive,
    '/location-history?user_id=u-exec&date=2026-12-01',
    height: 1300,
  ),
  _c('analytics_executive', executive, '/analytics', height: 2600),
  _c('analytics_admin', admin, '/analytics', height: 2900),
  _c('alerts', supervisor, '/alerts'),
  _c('my_team', supervisor, '/my-team'),
  _c('work_reports', admin, '/work-reports?date=2026-12-21'),
  _c('work_reports_own', executive, '/work-reports'),
  _c('work_report', supervisor, '/work-reports/u-exec/day/2026-12-21', height: 2300),
  _c('work_report_today', executive, '/work-reports/u-exec/day/2026-12-22'),
  _c('profile', supervisor, '/profile'),
  _c('users', admin, '/users'),
  _c('users_pending', admin, '/users', tap: 'Pending requests (1)'),
  _c('teams', admin, '/teams'),
  _c('audit', admin, '/admin/audit'),
  _c('settings_rules', admin, '/admin/settings'),
  _c('settings_holidays', admin, '/admin/settings', tap: 'Holidays'),
  _c('settings_automation', admin, '/admin/settings', tap: 'Automation'),
  _c('duplicates', admin, '/admin/duplicates'),
  _c('reports', admin, '/reports'),
  _c('reports_executive', executive, '/reports'),
  _c('report_dialog', admin, '/reports', tap: 'Invoice Register'),
];

void main() {
  setUpAll(loadAppFonts);

  for (final (kind, width) in [('phone', phone.width), ('desktop', desktop.width)]) {
    for (final c in _cases) {
      testWidgets('${c.name} ($kind)', (tester) async {
        await openApp(
          tester,
          size: Size(width, c.height),
          user: c.user,
          route: c.route,
          answers: c.answers,
        );
        if (c.tap != null) await tester.tapText(c.tap!);
        await expectScreenshot(tester, 'screen_${c.name}_$kind');
      });
    }
  }
}
