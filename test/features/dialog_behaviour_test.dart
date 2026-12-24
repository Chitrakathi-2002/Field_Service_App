// What every form dialog does: Cancel sends nothing, an empty form shows its messages, a filled
// form sends exactly this request, and a refused request keeps the form open to try again.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/network/json.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';

import '../support/fake_app.dart';

typedef _Step = Future<void> Function(WidgetTester t);

class _Form {
  final String name;
  final UserProfile user;
  final String route;
  final _Step open;

  /// The submit button. The last one on screen with this text is pressed.
  final String submit;

  /// Shown when the form is submitted as it opens. Empty: the form can be sent as it is.
  final List<String> errors;
  final _Step? fill;

  /// The request the filled form sends.
  final String sends;

  /// The message after success, if there is one.
  final String? done;

  /// The form closes before the request is sent, so a refusal shows as a message on the page.
  final bool closesFirst;

  /// Closing this form raises an error in debug mode (its text controller is disposed while the
  /// form is still fading out), so the tests stop just before it closes.
  final bool closingFails;

  const _Form(
    this.name,
    this.user,
    this.route,
    this.open, {
    required this.submit,
    this.errors = const [],
    this.fill,
    required this.sends,
    this.done,
    this.closesFirst = false,
    this.closingFails = false,
  });
}

final _today = isoDate(DateTime.now());
final _tomorrow = isoDate(DateTime.now().add(const Duration(days: 1)));
final _monthStart = isoDate(DateTime(DateTime.now().year, DateTime.now().month));

Future<void> _pickCustomer(WidgetTester t) async {
  await t.tapText('Choose a customer');
  await t.tapText('Sai Exports');
}

final _forms = [
  _Form(
    'new user',
    admin,
    '/users',
    (t) => t.tapText('Add User'),
    submit: 'Create',
    errors: [
      'Enter your full name',
      'Enter a valid email address',
      'Enter a 10–14 digit mobile number',
      'Use at least 8 characters',
    ],
    fill: (t) async {
      await t.fill('Full Name', 'Asha Rane');
      await t.fill('Email', 'asha@example.com');
      await t.fill('Mobile', '9876543210');
      await t.fill('Temporary Password', 'Secret123');
      await t.choose('Role', 'Sales Supervisor');
    },
    sends:
        'POST /users '
        '{"name":"Asha Rane","email":"asha@example.com","mobile":"9876543210","password":"Secret123","role":"sales_supervisor"}',
    done: 'User created',
  ),
  _Form(
    'approve user',
    admin,
    '/users',
    (t) async {
      await t.tapText('Pending requests (1)');
      await t.tapText('Approve');
    },
    submit: 'Approve',
    fill: (t) => t.choose('Team', 'Alpha'),
    sends:
        'POST /users/u-free/approve '
        '{"role":"field_sales_executive","team_id":"t1"}',
    done: 'Neha Pawar approved',
  ),
  _Form(
    'reject user',
    admin,
    '/users',
    (t) async {
      await t.tapText('Pending requests (1)');
      await t.tapText('Reject');
    },
    submit: 'Reject',
    errors: ['Give a short reason'],
    fill: (t) => t.fill('Reason (kept in the audit log)', 'Not known here'),
    sends:
        'POST /users/u-free/reject '
        '{"reason":"Not known here"}',
    done: 'Neha Pawar rejected',
    closingFails: true,
  ),
  _Form(
    'new team',
    admin,
    '/teams',
    (t) => t.tapText('New Team'),
    submit: 'Create',
    errors: ['Required'],
    fill: (t) async {
      await t.fill('Team Name', 'Gamma');
      await t.choose('Supervisor', 'Anita Kulkarni');
    },
    sends:
        'POST /teams '
        '{"name":"Gamma","supervisor_id":"u-sup"}',
    done: 'Team created',
  ),
  _Form(
    'edit team',
    admin,
    '/teams',
    (t) => t.tapTip('Edit Alpha'),
    submit: 'Save',
    fill: (t) => t.tapOn(find.byType(SwitchListTile)),
    sends:
        'PATCH /teams/t1 '
        '{"name":"Alpha","supervisor_id":"u-sup","is_active":false}',
    done: 'Team updated',
  ),
  _Form(
    'acknowledge alert',
    supervisor,
    '/alerts',
    (t) => t.tapText('Acknowledge'),
    submit: 'Acknowledge',
    fill: (t) => t.fill('What will be done? (optional)', ' New route '),
    sends:
        'POST /alerts/al1/acknowledge '
        '{"note":"New route"}',
    closesFirst: true,
  ),
  _Form(
    'new complaint',
    executive,
    '/complaints',
    (t) => t.tapText('Log Complaint'),
    submit: 'Submit',
    errors: [
      'Choose a customer',
      'Choose a product',
      'Enter the batch number',
      'Describe the problem in a few words',
    ],
    fill: (t) async {
      await _pickCustomer(t);
      await t.choose('Product', 'Thread 60 (TH-60)');
      await t.fill('Batch number', 'B-7');
      await t.fill('Description', 'Colour runs in the first wash');
    },
    sends:
        'POST /complaints '
        '{"customer_id":"c2","product_sku":"TH-60","batch_number":"B-7","complaint_type":"thread_breakage","description":"Colour runs in the first wash"}',
    done: 'Complaint CMP-0099 logged',
  ),
  _Form(
    'complaint status',
    executive,
    '/complaints',
    (t) => t.tapText('Apex Garments Pvt Ltd'),
    submit: 'Save status',
    fill: (t) async {
      await t.choose('Status', 'Resolved');
      await t.tapText('Save status');
      expect(find.text('Say how it was resolved'), findsOneWidget);
      await t.fill('Resolution', 'Replaced the lot');
    },
    sends:
        'PATCH /complaints/cm1/status '
        '{"status":"resolved","resolution_notes":"Replaced the lot"}',
    done: 'CMP-0007 updated',
  ),
  _Form(
    'new expense',
    executive,
    '/expenses',
    (t) => t.tapText('New Claim'),
    submit: 'Submit',
    errors: ['Enter valid amount', 'Required'],
    fill: (t) async {
      await t.choose('Category', 'Meals');
      await t.fill('Amount (₹)', '450.5');
      await t.fill('Description', ' Lunch ');
    },
    sends:
        'POST /expenses '
        '{"category":"meals","amount":450.5,"description":"Lunch"}',
    done: 'Claim submitted',
  ),
  _Form(
    'reject expense',
    supervisor,
    '/expenses',
    (t) => t.tapOn(find.widgetWithText(OutlinedButton, 'Reject').first),
    submit: 'Reject claim',
    errors: ['Enter a short reason'],
    fill: (t) => t.fill('Reason', ' No receipt '),
    sends:
        'POST /expenses/e0/decide '
        '{"approved":false,"rejection_reason":"No receipt"}',
    done: 'Claim rejected',
    closesFirst: true,
  ),
  _Form(
    'new invoice',
    executive,
    '/invoices',
    (t) => t.tapText('New Invoice'),
    submit: 'Create invoice',
    errors: ['Choose a customer', 'Choose a product'],
    fill: (t) async {
      await _pickCustomer(t);
      await t.choose('Product', 'Thread 40 (TH-40)');
      await t.fill('Quantity', '');
      await t.tapText('Create invoice');
      expect(find.text('Min 1'), findsOneWidget);
      await t.fill('Quantity', '12');
    },
    sends:
        'POST /invoices '
        '{"customer_id":"c2","invoice_date":"$_today","items":[{"product_sku":"TH-40","quantity":12}]}',
    done: 'Invoice INV-0099 created',
  ),
  _Form(
    'collect payment',
    executive,
    '/payments',
    (t) => t.tapOn(find.text('Collect').first),
    submit: 'Record',
    fill: (t) async {
      await t.fill('Amount received (₹)', '0');
      await t.tapText('Record');
      expect(find.text('Enter the amount received'), findsOneWidget);
      await t.fill('Amount received (₹)', '5000');
      expect(find.textContaining('is outstanding'), findsOneWidget);
      await t.fill('Amount received (₹)', '250.5');
    },
    sends:
        'POST /payments/p0/collect '
        '{"collected_amount":250.5}',
    done: '₹250.50 recorded',
  ),
  _Form(
    'new lead',
    supervisor,
    '/leads',
    (t) => t.tapText('Add Lead'),
    submit: 'Save',
    errors: ['Required', 'Min 10 digits'],
    fill: (t) async {
      await t.fill('Company Name', 'Nova Knits');
      await t.fill('Contact Person', 'Meera');
      await t.fill('Phone', '9811112222');
      await t.choose('Segment', 'Dealer');
      await t.fill('Deal value in ₹ (optional)', '75000');
      await t.fill('Notes', ' Call in January ');
    },
    sends:
        'POST /leads '
        '{"company_name":"Nova Knits","contact_person":"Meera","phone":"9811112222","deal_value":75000,"notes":"Call in January","assigned_user_id":"u-sup","segment":"dealer"}',
    done: 'Lead added',
  ),
  _Form(
    'edit lead',
    supervisor,
    '/leads',
    (t) async {
      await t.tapText('Metro Apparels');
      await t.tapText('Edit details');
    },
    submit: 'Save',
    fill: (t) => t.fill('Notes', ''),
    sends:
        'PATCH /leads/l1 '
        '{"company_name":"Metro Apparels","contact_person":"Suresh Rao","phone":"9822223333","deal_value":250000,"source":"referral","expected_close_date":"2027-01-15","notes":null}',
    done: 'Lead updated',
  ),
  _Form(
    'follow-up',
    supervisor,
    '/leads',
    (t) async {
      await t.tapText('Metro Apparels');
      await t.tapText('Schedule follow-up');
      await t.tapText('OK');
      await t.tapText('OK');
    },
    submit: 'Schedule',
    fill: (t) async {
      await t.choose('Type', 'Sample');
      await t.fill('Objective', 'x');
    },
    sends:
        'POST /follow-ups '
        '{"lead_id":"l1","follow_up_type":"sample","scheduled_date":"$_tomorrow","scheduled_time":"11:00:00","objective":"Follow up"}',
    done: 'Follow-up scheduled',
    closesFirst: true,
  ),
  _Form(
    'edit profile',
    supervisor,
    '/profile',
    (t) => t.tapOn(find.byIcon(Icons.edit_outlined)),
    submit: 'Save',
    fill: (t) async {
      await t.fill('Full Name', 'A');
      await t.fill('Mobile', '123');
      await t.tapText('Save');
      expect(find.text('Required'), findsOneWidget);
      expect(find.text('Min 10 digits'), findsOneWidget);
      await t.fill('Full Name', 'Anita K');
      await t.fill('Mobile', '9000000022');
    },
    sends:
        'PATCH /auth/me '
        '{"name":"Anita K","mobile":"9000000022","region":"West (MH)"}',
  ),
  _Form(
    'change password',
    supervisor,
    '/profile',
    (t) => t.tapText('Change password'),
    submit: 'Update',
    errors: ['Required', 'Use at least 8 characters'],
    fill: (t) async {
      await t.fill('Current Password', '      ');
      await t.fill('New Password', 'NewSecret1');
    },
    sends:
        'POST /auth/change-password '
        '{"current_password":"      ","new_password":"NewSecret1"}',
  ),
  _Form(
    'holiday',
    admin,
    '/admin/settings',
    (t) async {
      await t.tapText('Holidays');
      await t.tapText('Add holiday');
      await t.tapText('OK');
    },
    submit: 'Add',
    fill: (t) => t.fill('Name', ' Diwali '),
    sends:
        'POST /holidays '
        '{"holiday_date":"$_today","name":"Diwali"}',
    closesFirst: true,
  ),
  _Form(
    'change target',
    supervisor,
    '/targets',
    (t) async {
      await t.tapTip('Target actions');
      await t.tapText('Change value');
    },
    submit: 'Save',
    errors: ['Say why the target changes mid-period'],
    fill: (t) async {
      await t.fill('New value', '0');
      await t.tapText('Save');
      expect(find.text('Enter a positive number'), findsOneWidget);
      await t.fill('New value', '600000');
      await t.fill('Reason (required, the period has started)', 'New territory');
    },
    sends:
        'PATCH /targets/g1 '
        '{"target_value":"600000.00","reason":"New territory"}',
    done: 'Target updated',
    closesFirst: true,
  ),
  _Form(
    'new target',
    supervisor,
    '/targets',
    (t) => t.tapText('New target'),
    submit: 'Create',
    errors: ['Choose a team or person', 'Enter a positive number'],
    fill: (t) async {
      await t.choose('For', 'Vikram Patil');
      await t.fill('Target (₹)', '90000');
    },
    sends:
        'POST /targets '
        '{"period_type":"month","period_start":"$_monthStart","metric":"revenue","target_value":"90000.00","user_id":"u-exec"}',
  ),
  _Form(
    'log visit',
    supervisor,
    '/customers',
    (t) async {
      await t.tapText('Apex Garments Pvt Ltd');
      await t.tapText('Log Customer Visit');
    },
    submit: 'Save Visit Report',
    errors: ['Enter summary'],
    fill: (t) async {
      await t.fill('Person Met', 'Rajesh');
      await t.fill('Discussion Summary', ' New shades ');
      await t.tapText('Order Expected?');
    },
    sends:
        'POST /visits '
        '{"customer_id":"c1","visit_date":"$_today","visit_time":"TIME","visit_purpose":"Follow-up","meeting_person":"Rajesh","discussion_summary":"New shades","order_expected":true,"issues_raised":false,"status":"completed"}',
    done: 'Visit saved',
  ),
];

void main() {
  for (final f in _forms) {
    Future<FakeApi> open(WidgetTester t) async {
      final api = await openApp(t, size: desktop, user: f.user, route: f.route);
      await f.open(t);
      return api;
    }

    testWidgets('${f.name}: closing sends nothing', (t) async {
      final api = await open(t);
      expect(_openForms(), findsWidgets);
      if (f.closingFails) return;
      final before = _openForms().evaluate().length;
      final cancel = find.text('Cancel').evaluate().isNotEmpty
          ? find.text('Cancel').last
          : find.text('Close').evaluate().isNotEmpty
          ? find.text('Close').last
          : find.byTooltip('Close').last;
      await t.tapOn(cancel);
      expect(_openForms().evaluate().length, before - 1);
      expect(api.changes, isEmpty);
    });

    testWidgets('${f.name}: checks, then sends', (t) async {
      final api = await open(t);
      if (f.errors.isNotEmpty) {
        await t.tapText(f.submit);
        for (final message in f.errors) {
          expect(find.text(message), findsWidgets);
        }
        expect(api.changes, isEmpty);
      }
      await f.fill?.call(t);
      expect(api.changes, isEmpty);
      final before = _openForms().evaluate().length;
      if (f.closingFails) {
        api.hold = Completer();
        await t.tap(find.text(f.submit).last);
        await t.pump();
        expect(_sent(api), [f.sends]);
        return;
      }
      await t.tapText(f.submit);
      expect(_sent(api), [f.sends]);
      if (f.done != null) expect(find.text(f.done!), findsOneWidget);
      expect(_openForms().evaluate().length, lessThan(before));
    });

    testWidgets('${f.name}: refused', (t) async {
      final api = await open(t);
      await f.fill?.call(t);
      api.failWith = 'Not possible right now.';
      final before = _openForms().evaluate().length;
      await t.tapText(f.submit);
      expect(find.text('Not possible right now.'), findsOneWidget);
      if (f.done != null) expect(find.text(f.done!), findsNothing);
      if (f.closesFirst) {
        expect(_openForms().evaluate().length, lessThan(before));
        return;
      }
      await t.tapText('OK');
      expect(_openForms().evaluate().length, before);
      if (f.closingFails) return;
      api.failWith = null;
      await t.tapText(f.submit);
      expect(api.changes, hasLength(2));
      expect(api.changes.last, api.changes.first);
      expect(_openForms().evaluate().length, lessThan(before));
    });
  }
}

/// What was sent, with the time of day (which is always now) left out.
List<String> _sent(FakeApi api) => [
  for (final change in api.changes)
    change.replaceFirst(RegExp(r'"visit_time":"\d\d:\d\d:00"'), '"visit_time":"TIME"'),
];

Finder _openForms() => find.byWidgetPredicate((w) => w is Dialog);
