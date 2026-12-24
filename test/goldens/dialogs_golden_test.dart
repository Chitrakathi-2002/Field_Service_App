// Screenshots of the dialogs and sheets, on a phone and a desktop window, on fixed data.
// Dialogs that show today's date (new invoice, follow-up, holiday, targets) are covered by
// test/features/dialog_behaviour_test.dart instead.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/features/auth/data/auth_models.dart';

import '../support/fake_app.dart';

typedef _Open = Future<void> Function(WidgetTester tester, FakeApi api);

final _onDuty = {'/tracking/status': trackingJson('on')};

final _dialogs = <(String, UserProfile, String, _Open)>[
  ('user_new', admin, '/users', (t, _) => t.tapText('Add User')),
  (
    'user_new_errors',
    admin,
    '/users',
    (t, _) async {
      await t.tapText('Add User');
      await t.tapText('Create');
    },
  ),
  (
    'user_new_saving',
    admin,
    '/users',
    (t, api) async {
      await t.tapText('Add User');
      await _fillUser(t);
      api.hold = Completer();
      await t.tap(find.text('Create'));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    },
  ),
  (
    'user_new_refused',
    admin,
    '/users',
    (t, api) async {
      await t.tapText('Add User');
      await _fillUser(t);
      api.failWith = 'This email is already in use.';
      await t.tapText('Create');
    },
  ),
  (
    'user_approve',
    admin,
    '/users',
    (t, _) async {
      await t.tapText('Pending requests (1)');
      await t.tapText('Approve');
    },
  ),
  (
    'user_approve_saving',
    admin,
    '/users',
    (t, api) async {
      await t.tapText('Pending requests (1)');
      await t.tapText('Approve');
      api.hold = Completer();
      await t.tap(find.text('Approve').last);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    },
  ),
  (
    'user_reject_errors',
    admin,
    '/users',
    (t, _) async {
      await t.tapText('Pending requests (1)');
      await t.tapText('Reject');
      await t.tapText('Reject');
    },
  ),
  ('user_deactivate', admin, '/users', (t, _) => t.tapOn(find.byType(Switch).first)),
  ('team_new', admin, '/teams', (t, _) => t.tapText('New Team')),
  ('team_edit', admin, '/teams', (t, _) => t.tapTip('Edit Alpha')),
  ('team_members', admin, '/teams', (t, _) => t.tapText('Alpha')),
  (
    'team_member_remove',
    admin,
    '/teams',
    (t, _) async {
      await t.tapText('Alpha');
      await t.tapTip('Remove Vikram Patil');
    },
  ),
  ('audit_export', admin, '/admin/audit', (t, _) => t.tapTip('Export CSV')),
  ('audit_entry', admin, '/admin/audit', (t, _) => t.tapText('Customer updated')),
  ('duplicate_merge', admin, '/admin/duplicates', (t, _) => t.tapText('Keep this')),
  ('alert_acknowledge', supervisor, '/alerts', (t, _) => t.tapText('Acknowledge')),
  ('complaint_new', executive, '/complaints', (t, _) => t.tapText('Log Complaint')),
  (
    'complaint_new_errors',
    executive,
    '/complaints',
    (t, _) async {
      await t.tapText('Log Complaint');
      await t.tapText('Submit');
    },
  ),
  ('complaint', executive, '/complaints', (t, _) => t.tapText('Apex Garments Pvt Ltd')),
  (
    'customer_picker',
    executive,
    '/complaints',
    (t, _) async {
      await t.tapText('Log Complaint');
      await t.tapText('Choose a customer');
    },
  ),
  ('customer', supervisor, '/customers', (t, _) => t.tapText('Apex Garments Pvt Ltd')),
  (
    'customer_history',
    supervisor,
    '/customers',
    (t, _) async {
      await t.tapText('Apex Garments Pvt Ltd');
      await t.tapTip('History');
    },
  ),
  (
    'customer_archive',
    supervisor,
    '/customers',
    (t, _) async {
      await t.tapText('Apex Garments Pvt Ltd');
      await t.tapTip('Archive');
    },
  ),
  (
    'customer_new_errors',
    supervisor,
    '/customers',
    (t, _) async {
      await t.tapText('Add Customer');
      await t.tapText('Create Customer');
    },
  ),
  (
    'visit_log',
    supervisor,
    '/customers',
    (t, _) async {
      await t.tapText('Apex Garments Pvt Ltd');
      await t.tapText('Log Customer Visit');
    },
  ),
  (
    'expense_new_errors',
    executive,
    '/expenses',
    (t, _) async {
      await t.tapText('New Claim');
      await t.tapText('Submit');
    },
  ),
  (
    'expense_reject_errors',
    supervisor,
    '/expenses',
    (t, _) async {
      await t.tapOn(find.widgetWithText(OutlinedButton, 'Reject'));
      await t.tapText('Reject claim');
    },
  ),
  ('invoice', executive, '/invoices', (t, _) => t.tapText('Apex Garments Pvt Ltd')),
  ('payment_collect', executive, '/payments', (t, _) => t.tapText('Collect')),
  ('lead', supervisor, '/leads', (t, _) => t.tapText('Metro Apparels')),
  (
    'lead_new_errors',
    supervisor,
    '/leads',
    (t, _) async {
      await t.tapText('Add Lead');
      await t.tapText('Save');
    },
  ),
  (
    'lead_edit',
    supervisor,
    '/leads',
    (t, _) async {
      await t.tapText('Metro Apparels');
      await t.tapText('Edit details');
    },
  ),
  (
    'notification_settings',
    executive,
    '/notifications',
    (t, _) => t.tapTip('Notification settings'),
  ),
  ('profile_edit', supervisor, '/profile', (t, _) => t.tapOn(find.byIcon(Icons.edit_outlined))),
  (
    'password_change_errors',
    supervisor,
    '/profile',
    (t, _) async {
      await t.tapText('Change password');
      await t.tapText('Update');
    },
  ),
  ('check_in_consent', executive, '/dashboard', (t, _) => t.tapText('Check in')),
];

Future<void> _fillUser(WidgetTester t) async {
  await t.fill('Full Name', 'Asha Rane');
  await t.fill('Email', 'asha@example.com');
  await t.fill('Mobile', '9876543210');
  await t.fill('Temporary Password', 'Secret123');
}

void main() {
  setUpAll(loadAppFonts);

  for (final (kind, size) in [('phone', phone), ('desktop', desktop)]) {
    for (final (name, user, route, open) in _dialogs) {
      testWidgets('$name ($kind)', (tester) async {
        final api = await openApp(tester, size: size, user: user, route: route);
        await open(tester, api);
        await expectScreenshot(tester, 'dialog_${name}_$kind');
      });
    }

    for (final button in ['Check out', 'Stop sharing']) {
      final name = button.toLowerCase().replaceAll(' ', '_');
      testWidgets('$name ($kind)', (tester) async {
        await openApp(tester, size: size, user: executive, answers: _onDuty);
        await tester.tapText(button);
        await expectScreenshot(tester, 'dialog_${name}_$kind');
      });
    }
  }
}
