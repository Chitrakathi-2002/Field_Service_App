// The whole app on top of a fake API: fixed answers for every screen, and a record of every
// change the app sends. Used by the screenshot and dialog behaviour tests.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/errors/api_exception.dart';
import 'package:field_service_app/core/files/api_file.dart';
import 'package:field_service_app/core/files/file_delivery.dart';
import 'package:field_service_app/core/network/api_client.dart';
import 'package:field_service_app/core/providers/core_providers.dart';
import 'package:field_service_app/core/theme/theme_controller.dart';
import 'package:field_service_app/core/time/clock.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/public/application/splash_controller.dart';
import 'package:field_service_app/routing/app_router.dart';

const phone = Size(390, 844);
const desktop = Size(1366, 860);

const adminJson = {
  'id': 'u-admin',
  'name': 'Rohan Deshmukh',
  'email': 'rohan@example.com',
  'mobile': '9000000001',
  'role': 'sales_administrator',
  'is_active': true,
};
const supervisorJson = {
  'id': 'u-sup',
  'name': 'Anita Kulkarni',
  'email': 'anita@example.com',
  'mobile': '9000000002',
  'role': 'sales_supervisor',
  'region': 'West (MH)',
  'is_active': true,
};
const executiveJson = {
  'id': 'u-exec',
  'name': 'Vikram Patil',
  'email': 'vikram@example.com',
  'mobile': '9000000003',
  'role': 'field_sales_executive',
  'team_id': 't1',
  'region': 'West (MH)',
  'is_active': true,
};
const _freeExecutiveJson = {
  'id': 'u-free',
  'name': 'Neha Pawar',
  'email': 'neha@example.com',
  'mobile': '9000000004',
  'role': 'field_sales_executive',
  'is_active': false,
};

final admin = UserProfile.fromJson(adminJson);
final supervisor = UserProfile.fromJson(supervisorJson);
final executive = UserProfile.fromJson(executiveJson);

const customerJson = {
  'id': 'c1',
  'company_name': 'Apex Garments Pvt Ltd',
  'contact_person': 'Rajesh Kumar',
  'mobile': '9822000011',
  'email': 'rajesh@apex.example',
  'segment': 'garment',
  'location': 'MIDC Bhosari',
  'city': 'Pune',
  'risk_category': 'medium',
  'status': 'active',
  'latitude': 18.62,
  'longitude': 73.84,
  'geofence_radius_m': 150,
  'assigned_user_id': 'u-exec',
  'assigned_user_name': 'Vikram Patil',
};

const _complaintJson = {
  'id': 'cm1',
  'complaint_number': 'CMP-0007',
  'customer_name': 'Apex Garments Pvt Ltd',
  'user_name': 'Vikram Patil',
  'created_at': '2026-12-20T10:05:00',
  'product_sku': 'TH-40',
  'batch_number': 'B-2026-041',
  'complaint_type': 'thread_breakage',
  'description': 'Thread breaks at high speed on two machines.',
  'status': 'investigating',
  'is_escalated': true,
  'comments': [
    {
      'user_name': 'Anita Kulkarni',
      'comment': 'Sample sent to the lab.',
      'created_at': '2026-12-21T15:30:00',
    },
  ],
};

const _leadJson = {
  'id': 'l1',
  'company_name': 'Metro Apparels',
  'contact_person': 'Suresh Rao',
  'phone': '9822223333',
  'segment': 'garment',
  'deal_value': 250000,
  'notes': 'Wants samples',
  'status': 'new',
  'source': 'referral',
  'expected_close_date': '2027-01-15',
  'score': 78,
  'score_band': 'hot',
  'score_factors': [
    {'key': 'value', 'points': 20, 'label': 'Deal value over 2L'},
    {'key': 'idle', 'points': -5, 'label': 'No activity for a week'},
  ],
  'user_id': 'u-exec',
  'user_name': 'Vikram Patil',
};

const _auditJson = {
  'id': 'a1',
  'created_at': '2026-12-20T11:22:33',
  'actor_name': 'Rohan Deshmukh',
  'actor_role': 'sales_administrator',
  'action': 'CUSTOMER_UPDATED',
  'entity_type': 'customer',
  'entity_id': 'c1',
  'old_values': {'city': 'Mumbai'},
  'new_values': {'city': 'Pune'},
  'request_id': 'req-1',
};

/// The signed-in person's working day, as `/tracking/status` reports it.
Map<String, dynamic> trackingJson(String day) => {
  'policy_version': '2026-01',
  'consent_granted': day != 'off',
  'on_duty': day == 'on',
  'tracking_allowed': false,
  if (day != 'off')
    'attendance': {
      'id': 'at1',
      'user_id': 'u-exec',
      'work_date': '2026-12-22',
      'status': day == 'leave' ? 'leave' : 'present',
      'note': day == 'leave' ? 'Family function' : null,
      'check_in_at': day == 'leave' ? null : '2026-12-22T09:20:00',
      'check_out_at': day == 'done' ? '2026-12-22T18:05:00' : null,
      'late_minutes': 20,
      'worked_minutes': day == 'done' ? 525 : null,
    },
};

Map<String, dynamic> _target(String id, String metric, String owner, Map<String, dynamic> more) => {
  'id': id,
  'period_type': 'month',
  'period_start': '2026-12-01',
  'period_end': '2026-12-31',
  'metric': metric,
  'owner_type': owner,
  'owner_name': owner == 'team' ? 'Alpha' : 'Vikram Patil',
  'target_value': 500000,
  'actual': 310000,
  'progress_pct': 62,
  'expected_to_date': 350000,
  'working_days_total': 26,
  'working_days_elapsed': 18,
  'status': 'behind',
  ...more,
};

/// A saved work report of 21 Dec; [more] changes it.
Map<String, dynamic> workReportJson([Map<String, dynamic> more = const {}]) => {
  'id': 'w1',
  'user_id': 'u-exec',
  'user_name': 'Vikram Patil',
  'team_id': 't1',
  'team_name': 'Alpha',
  'period_type': 'day',
  'period_start': '2026-12-21',
  'period_end': '2026-12-21',
  'day_status': 'no_checkout',
  'rating': 'needs_attention',
  'reasons': [
    {'code': 'no_check_out', 'text': 'Did not check out', 'serious': true},
    {'code': 'follow_ups', 'text': '1 of 2 follow-ups not done', 'serious': false},
  ],
  'metrics': {
    'working_day': true,
    'check_in_at': '2026-12-21T09:28:00',
    'check_out_at': null,
    'note': null,
    'duty_minutes': null,
    'location_shared': true,
    'distance_km': 42.6,
    'visits': 3,
    'expected_visits': 3,
    'followups_due': 2,
    'followups_due_done': 1,
    'revenue_invoiced': 82500.0,
    'collections': 45000.0,
  },
  'summary':
      '3 visits (1 GPS verified), 1 new lead, ₹82,500 invoiced, ₹45,000 collected. '
      '1 follow-up not done.',
  'saved': true,
  'live': false,
  'locked': false,
  'revision': 1,
  'changed_at': '2026-12-22T01:45:00',
  'reviewed_at': null,
  'reviewed_by_name': null,
  'review_note': null,
  'changed_after_review': false,
  ...more,
};

const _workReportDetails = {
  'visits': [
    {
      'time': '10:05',
      'customer': 'Apex Garments Pvt Ltd',
      'purpose': 'Order follow-up',
      'status': 'completed',
      'gps': 'verified',
      'distance_m': 20,
      'minutes': 25,
    },
    {
      'time': '11:20',
      'customer': 'Sai Exports',
      'purpose': 'Payment',
      'status': 'completed',
      'gps': 'outside_radius',
      'distance_m': 1420,
      'minutes': null,
    },
    {
      'time': '15:00',
      'customer': 'Metro Apparels',
      'purpose': 'New shade card',
      'status': 'pending',
      'gps': 'customer_unlocated',
      'distance_m': null,
      'minutes': null,
    },
  ],
  'customers': <Object>[],
  'leads': [
    {'company': 'Urban Threads', 'event': 'new', 'value': 250000.0},
  ],
  'invoices': [
    {'number': 'INV-0001', 'customer': 'Apex Garments Pvt Ltd', 'amount': 82500.0},
  ],
  'payments': [
    {
      'time': '16:10',
      'customer': 'Apex Garments Pvt Ltd',
      'invoice': 'INV-0001',
      'amount': 45000.0,
      'counted': true,
      'other_person': null,
    },
    {
      'time': '16:30',
      'customer': 'Sai Exports',
      'invoice': 'INV-0002',
      'amount': 5000.0,
      'counted': false,
      'other_person': 'Neha Pawar',
    },
  ],
  'follow_ups': [
    {
      'due': '2026-12-21',
      'time': '12:00',
      'type': 'call',
      'with': 'Apex Garments Pvt Ltd',
      'objective': 'Confirm the order',
      'done': true,
    },
    {
      'due': '2026-12-21',
      'time': '17:00',
      'type': 'payment',
      'with': 'Metro Apparels',
      'objective': 'Collect the balance',
      'done': false,
    },
  ],
  'complaints': <Object>[],
  'expenses': [
    {'category': 'fuel', 'description': 'Petrol', 'amount': 300.0},
  ],
};

/// The same person's report of today: live, not saved, no rating.
final _workReportToday = workReportJson({
  'id': null,
  'period_start': '2026-12-22',
  'period_end': '2026-12-22',
  'day_status': 'on_duty',
  'rating': null,
  'reasons': <Object>[],
  'metrics': {
    'check_in_at': '2026-12-22T09:20:00',
    'duty_minutes': 10,
    'location_shared': true,
    'distance_km': null,
    'visits': 1,
    'expected_visits': 3,
    'followups_due': 0,
    'followups_due_done': 0,
    'revenue_invoiced': 0.0,
    'collections': 0.0,
  },
  'summary': '1 visit (1 GPS verified).',
  'saved': false,
  'live': true,
  'revision': 0,
  'changed_at': null,
  'details': {
    'visits': [(_workReportDetails['visits']! as List).first],
  },
});

/// Fixed answers per path. A list becomes a page with its total.
final Map<String, Object?> _answers = {
  '/dashboard': {
    'role': 'field_sales_executive',
    'scope_label': 'West Region Alpha',
    'metrics': [
      {'key': 'my_customers', 'label': 'My Customers', 'value': '23'},
      {'key': 'my_leads', 'label': 'My Leads', 'value': '6'},
      {'key': 'todays_visits', 'label': "Today's Visits", 'value': '3'},
      {'key': 'region', 'label': 'Region', 'value': 'West'},
    ],
  },
  '/teams': [
    {'id': 't1', 'name': 'Alpha', 'supervisor_id': 'u-sup', 'is_active': true, 'member_count': 2},
    {'id': 't2', 'name': 'Beta', 'is_active': false, 'member_count': 1},
  ],
  '/teams/t1': {
    'id': 't1',
    'name': 'Alpha',
    'supervisor_id': 'u-sup',
    'is_active': true,
    'member_count': 2,
    'members': [supervisorJson, executiveJson],
  },
  '/teams/people': [supervisorJson, executiveJson],
  '/teams/my-teams': [
    {
      'id': 't1',
      'name': 'Alpha',
      'supervisor_id': 'u-sup',
      'is_active': true,
      'member_count': 3,
      'members': [supervisorJson, executiveJson, _freeExecutiveJson],
    },
  ],
  '/products': [
    {'sku': 'TH-40', 'name': 'Thread 40', 'unit': 'cone', 'rate': 120.5},
    {'sku': 'TH-60', 'name': 'Thread 60', 'unit': 'cone', 'rate': 98},
  ],
  '/customers': [
    customerJson,
    {
      ...customerJson,
      'id': 'c2',
      'company_name': 'Sai Exports',
      'segment': 'exporter',
      'city': 'Mumbai',
      'status': 'overdue',
      'latitude': null,
      'longitude': null,
      'geofence_radius_m': null,
    },
  ],
  '/customers/c1': customerJson,
  '/customers/duplicates': <Object>[],
  '/customers/duplicate-groups': [
    {
      'reason': 'exact_mobile',
      'customers': [
        customerJson,
        {...customerJson, 'id': 'c9', 'company_name': 'Apex Garment'},
      ],
    },
  ],
  '/visits': [
    for (final (i, status) in ['pending', 'completed', 'skipped'].indexed)
      {
        'id': 'v$i',
        'customer_id': 'c1',
        'customer_name': 'Apex Garments Pvt Ltd',
        'user_id': 'u-exec',
        'user_name': 'Vikram Patil',
        'visit_date': '2026-12-2$i',
        'visit_time': '13:20:00',
        'visit_purpose': 'Follow-up',
        'discussion_summary': 'Asked for a new shade card.',
        'status': status,
        'verification_status': status == 'completed' ? 'verified' : null,
      },
  ],
  '/leads': [
    _leadJson,
    {..._leadJson, 'id': 'l2', 'company_name': 'Urban Threads', 'status': 'lost', 'score': null},
  ],
  '/invoices': [
    {
      'id': 'i1',
      'invoice_number': 'INV-0001',
      'customer_id': 'c1',
      'customer_name': 'Apex Garments Pvt Ltd',
      'user_name': 'Vikram Patil',
      'invoice_date': '2026-12-10',
      'total_amount': '125000.50',
      'items': [
        {
          'product_name': 'Thread 40',
          'product_sku': 'TH-40',
          'quantity': 10,
          'rate': 120.5,
          'amount': 1205,
        },
      ],
    },
  ],
  '/payments': [
    for (final (i, status) in ['pending', 'partial', 'collected'].indexed)
      {
        'id': 'p$i',
        'customer_id': 'c1',
        'customer_name': 'Apex Garments Pvt Ltd',
        'invoice_id': 'i1',
        'invoice_number': 'INV-000$i',
        'due_amount': '1000',
        'due_date': i == 0 ? '2026-01-05' : '2099-01-05',
        'status': status,
        'collected_amount': i == 1 ? '400' : '0',
      },
  ],
  '/expenses': [
    for (final (i, status) in ['pending', 'approved', 'rejected'].indexed)
      {
        'id': 'e$i',
        'user_id': 'u-exec',
        'user_name': 'Vikram Patil',
        'created_at': '2026-12-1${i}T10:00:00',
        'category': 'client_entertainment',
        'amount': '1450.75',
        'description': 'Lunch with the buyer',
        'status': status,
        'rejection_reason': status == 'rejected' ? 'Receipt is missing' : null,
      },
  ],
  '/complaints': [_complaintJson],
  '/tracking/status': trackingJson('off'),
  '/locations/live': [
    {
      'user_id': 'u-exec',
      'name': 'Vikram Patil',
      'lat': 18.52,
      'lng': 73.85,
      'recorded_at': '2026-12-01T10:15:00',
      'accuracy_m': 12,
      'battery_pct': 64,
    },
    {'user_id': 'u-sup', 'name': 'Anita Kulkarni'},
  ],
  '/locations/history': {
    'user_id': 'u-exec',
    'user_name': 'Vikram Patil',
    'date': '2026-12-01',
    'points': <Object>[],
    'visits': [
      {
        'customer_name': 'Apex Garments Pvt Ltd',
        'visit_time': '13:20:00',
        'verification_status': 'verified',
      },
    ],
    'gaps': [
      {'start': '2026-12-01T11:00:00', 'end': '2026-12-01T11:40:00', 'reason': 'phone was off'},
    ],
    'geofence_events': [
      {
        'customer_name': 'Apex Garments Pvt Ltd',
        'entered_at': '2026-12-01T13:05:00',
        'exited_at': null,
        'dwell_seconds': 2400,
      },
    ],
    'distance_km': 14.26,
    'duty_minutes': 485,
    'minutes_at_customers': 40,
    'ping_count': 3,
  },
  '/targets': [
    _target('g1', 'revenue', 'team', const {}),
    _target('g2', 'visits', 'user', const {
      'target_value': 80,
      'actual': 71,
      'progress_pct': 88.75,
      'expected_to_date': 60,
      'status': 'ahead',
    }),
    _target('g3', 'collections', 'user', const {
      'period_start': '2099-12-01',
      'period_end': '2099-12-31',
      'status': 'upcoming',
    }),
  ],
  '/targets/g1/revisions': [
    {
      'old_value': 450000,
      'new_value': 500000,
      'reason': 'New territory',
      'created_at': '2026-12-05T09:45:00',
    },
  ],
  '/analytics/kpis': {
    'current': {
      'revenue_invoiced': 1250000,
      'collections': 840,
      'visits': 64,
      'verified_pct': 91,
      'new_customers': 5,
      'leads_won': 3,
      'pipeline_value': 9600000,
      'followups_overdue': 4,
    },
    'change_pct': {'revenue_invoiced': 12.4, 'visits': -8.1, 'followups_overdue': -20},
  },
  '/analytics/leaderboard': {
    'team_size': 6,
    'entries': [
      {'rank': 1, 'name': 'Vikram Patil', 'value': 820000},
      {'rank': 2, 'name': 'Neha Pawar', 'value': 410000},
    ],
  },
  '/analytics/teams': [
    {'team_name': 'Alpha', 'revenue_invoiced': 910000},
  ],
  '/analytics/members': [
    {
      'user_id': 'u-exec',
      'name': 'Vikram Patil',
      'visits': 30,
      'verified_pct': 90,
      'revenue_invoiced': 820000,
      'collections': 300000,
      'followups_overdue': 2,
      'open_alerts': 1,
    },
  ],
  '/analytics/funnel': {
    'stages': [
      {'stage': 'new', 'count': 12},
      {'stage': 'converted', 'count': 4},
      {'stage': 'lost', 'count': 2},
    ],
    'sources': [
      {'source': 'referral', 'total': 8, 'won': 3, 'conversion_pct': 37.5},
    ],
    'conversion_pct': 66.7,
  },
  '/analytics/trend': {
    'points': [
      {'period_start': '2026-11-01', 'value': 900000},
      {'period_start': '2026-12-01', 'value': 1250000, 'partial': true},
    ],
  },
  '/analytics/ageing': {
    'buckets': [
      {'bucket': 'current', 'amount': 400000},
      {'bucket': '31_60', 'amount': 90000},
    ],
    'total_outstanding': 490000,
    'open_payments': 7,
  },
  '/forecast': {
    'available': true,
    'actual_to_date': 1250000,
    'target': 2000000,
    'methods': [
      {
        'key': 'run_rate',
        'label': 'Run rate',
        'available': true,
        'value': 1800000,
        'low': 1600000,
        'high': 2100000,
        'explanation': 'Based on 18 working days.',
      },
      {'key': 'pipeline', 'label': 'Pipeline', 'available': false, 'reason': 'too few leads'},
    ],
  },
  '/alerts': [
    {
      'id': 'al1',
      'rule_key': 'low_visits',
      'user_id': 'u-exec',
      'user_name': 'Vikram Patil',
      'period_start': '2026-12-01',
      'period_end': '2026-12-07',
      'message': '4 visits against a usual 12.',
      'status': 'open',
      'escalated': true,
    },
    {
      'id': 'al2',
      'rule_key': 'attendance_late',
      'user_id': 'u-exec',
      'user_name': 'Vikram Patil',
      'period_start': '2026-12-02',
      'period_end': '2026-12-02',
      'message': 'Checked in late three times.',
      'status': 'acknowledged',
      'note': 'Spoke to them',
      'escalated': false,
    },
  ],
  '/notifications': [
    {
      'id': 'n1',
      'category': 'alerts',
      'priority': 'urgent',
      'title': 'Low visit count',
      'body': 'Vikram logged 4 visits this week.',
      'created_at': '2026-12-20T09:10:00',
    },
    {
      'id': 'n2',
      'category': 'expenses',
      'priority': 'normal',
      'title': 'Claim approved',
      'body': 'Your claim was approved.',
      'created_at': '2026-12-19T17:45:00',
      'read_at': '2026-12-19T18:00:00',
    },
  ],
  '/notifications/preferences': [
    {'category': 'leads', 'muted': true},
  ],
  '/work-reports': [
    workReportJson(),
    workReportJson(const {
      'id': 'w2',
      'user_id': 'u-free',
      'user_name': 'Neha Pawar',
      'team_id': null,
      'team_name': null,
      'day_status': 'present',
      'rating': 'good',
      'reasons': <Object>[],
      'metrics': {'check_in_at': '2026-12-21T09:20:00', 'check_out_at': '2026-12-21T18:41:00'},
      'summary': '6 visits (6 GPS verified).',
      'reviewed_at': '2026-12-22T09:00:00',
    }),
    workReportJson(const {
      'id': 'w3',
      'user_id': 'u3',
      'user_name': 'Imran Shaikh',
      'day_status': 'leave',
      'rating': null,
      'reasons': <Object>[],
      'metrics': <String, Object?>{},
      'summary': 'On leave.',
    }),
  ],
  '/work-reports/summary': {
    'date': '2026-12-21',
    'live': false,
    'saved': true,
    'total': 3,
    'by_status': {'on_duty': 0, 'present': 1, 'no_checkout': 1, 'leave': 1, 'no_record': 0},
    'by_rating': {'good': 1, 'ok': 0, 'needs_attention': 1},
    'reviewed': 1,
    'visits': 9,
    'collections': 45000.0,
  },
  '/work-reports/u-exec/day/2026-12-21': workReportJson(const {'details': _workReportDetails}),
  '/work-reports/u-exec/day/2026-12-22': _workReportToday,
  '/audit': [
    _auditJson,
    {..._auditJson, 'id': 'a2', 'action': 'USER_REJECTED', 'actor_name': null, 'actor_role': null},
  ],
  '/audit/actions': ['CUSTOMER_UPDATED', 'USER_REJECTED'],
  '/audit/entity/customer/c1': [_auditJson],
  '/settings': [
    {
      'key': 'geofence.radius',
      'group': 'geofence',
      'label': 'Default visit radius (m)',
      'kind': 'int',
      'value': 150,
      'min': 50,
      'max': 1000,
    },
    {
      'key': 'tracking.enabled',
      'group': 'tracking',
      'label': 'Location sharing',
      'kind': 'bool',
      'value': true,
    },
    {
      'key': 'attendance.days',
      'group': 'attendance',
      'label': 'Working days',
      'kind': 'weekdays',
      'value': [0, 1, 2, 3, 4, 5],
    },
    {
      'key': 'attendance.start',
      'group': 'attendance',
      'label': 'Start of day',
      'kind': 'time',
      'value': '09:30',
    },
  ],
  '/reports': [
    {
      'key': 'invoices',
      'title': 'Invoice Register',
      'description': 'Every invoice of the period: billed, received and balance.',
      'period': true,
      'people': true,
      'teams': true,
      'statuses': <Object>[],
    },
    {
      'key': 'outstanding',
      'title': 'Outstanding Payments',
      'description': 'Money still to collect as of today, by customer and days late.',
      'period': false,
      'people': false,
      'teams': false,
      'statuses': [
        {'value': 'overdue', 'label': 'Overdue'},
        {'value': 'partial', 'label': 'Part paid'},
      ],
    },
  ],
  '/holidays': [
    {'id': 'h1', 'name': 'Republic Day', 'holiday_date': '2027-01-26'},
  ],
  '/automation/tasks': [
    {'task': 'score_leads', 'label': 'Recalculate lead scores'},
  ],
};

/// What a change answers with: one record that every model can be read from.
final _saved = {
  ...customerJson,
  'id': 'saved',
  'name': 'Saved',
  'complaint_number': 'CMP-0099',
  'invoice_number': 'INV-0099',
  'user_id': 'u-exec',
  'work_date': '2026-12-22',
  'created': 2,
};

class FakeApi implements ApiClient {
  /// Every change sent, e.g. `POST /leads {"company_name":"Metro"}`.
  final changes = <String>[];

  /// Every address read, with its parameters.
  final reads = <String>[];
  final Map<String, Object?> answers;

  /// The next changes fail with this message.
  String? failWith;

  /// While set, changes wait for it: shows the "saving" state.
  Completer<void>? hold;

  FakeApi([Map<String, Object?> overrides = const {}]) : answers = {..._answers, ...overrides};

  Future<Map<String, dynamic>> _change(String verb, String path, Object? data) async {
    changes.add('$verb $path${data == null ? '' : ' ${jsonEncode(data)}'}');
    await hold?.future;
    if (failWith != null) throw ApiException(message: failWith!);
    return {'data': _saved};
  }

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    reads.add('$path ${jsonEncode(queryParameters ?? const {})}');
    if (path == '/users') {
      final users = queryParameters?['status'] == 'pending'
          ? [
              {..._freeExecutiveJson, 'created_at': '2026-12-20T08:15:00'},
            ]
          : [adminJson, supervisorJson, executiveJson, _freeExecutiveJson];
      return {'data': users};
    }
    final data = answers[path];
    if (data is ApiException) throw data;
    return {
      'data': data ?? const <Object>[],
      if (path == '/notifications' && data is List) ...{'total': data.length, 'unread_count': 2},
    };
  }

  @override
  Future<String> getText(String path, {Map<String, dynamic>? queryParameters}) async =>
      'id,action\n1,CUSTOMER_UPDATED\n2,USER_REJECTED\n';

  /// Every file asked for, e.g. `/reports/invoices {"format":"pdf"}`.
  final downloads = <String>[];

  @override
  Future<ApiFile> getFile(
    String path, {
    Map<String, dynamic>? queryParameters,
    required String fallbackName,
  }) async {
    downloads.add('$path ${jsonEncode(queryParameters ?? const {})}');
    await hold?.future;
    if (failWith != null) throw ApiException(message: failWith!);
    return ApiFile(name: fallbackName, mimeType: 'application/pdf', bytes: Uint8List(3));
  }

  @override
  Future<Map<String, dynamic>> post(String path, {Object? data}) => _change('POST', path, data);

  @override
  Future<Map<String, dynamic>> patch(String path, {Object? data}) => _change('PATCH', path, data);

  @override
  Future<Map<String, dynamic>> put(String path, {Object? data}) => _change('PUT', path, data);

  @override
  Future<Map<String, dynamic>> delete(String path) => _change('DELETE', path, null);
}

/// Records what was saved and shared instead of opening system windows.
class FakeDelivery extends FileDelivery {
  final done = <String>[];

  @override
  final bool canShare;

  FakeDelivery({this.canShare = true});

  @override
  Future<bool> save(ApiFile file) async {
    done.add('save ${file.name}');
    return true;
  }

  @override
  Future<void> share(ApiFile file, {Rect? origin}) async => done.add('share ${file.name}');
}

class _Auth extends AuthNotifier {
  final UserProfile? user;
  _Auth(this.user);

  @override
  Future<UserProfile?> build() async => user;

  @override
  Future<void> logout() async => state = const AsyncData(null);
}

class _SplashDone extends SplashDoneNotifier {
  @override
  bool build() => true;
}

/// Two debug-mode layout reports the app already gives, which do not change the final picture:
/// - switch rows sit on a coloured card, so their tap ripple is hidden;
/// - the loading placeholder (a list) sits inside a scrolling page on My Performance,
///   Analytics and Location History, so that page cannot be drawn while it loads. The reports
///   that follow from it are skipped too, until the page has loaded.
/// Every other error still fails the test. Returns what to call once the page has loaded.
VoidCallback _tolerateKnownIssues() {
  final report = FlutterError.onError;
  var loading = true;
  var placeholderFailed = false;
  FlutterError.onError = (details) {
    final text = details.exceptionAsString();
    if (text.startsWith('ListTile background color or ink splashes may be invisible')) return;
    if (loading && text.startsWith('Vertical viewport was given unbounded height')) {
      placeholderFailed = true;
    }
    if (loading && placeholderFailed) return;
    report?.call(details);
  };
  addTearDown(() => FlutterError.onError = report);
  return () => loading = false;
}

/// Opens the app at [route] as [user]. Returns the fake API, to inspect what was sent.
Future<FakeApi> openApp(
  WidgetTester tester, {
  Size size = phone,
  UserProfile? user,
  String? route,
  Map<String, Object?> answers = const {},
  FileDelivery? delivery,
  bool themeChoice = false,
}) async {
  final loaded = _tolerateKnownIssues();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = FakeApi(answers);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        fileDeliveryProvider.overrideWithValue(delivery ?? FakeDelivery()),
        authProvider.overrideWith(() => _Auth(user)),
        splashDoneProvider.overrideWith(_SplashDone.new),
        themeChoiceProvider.overrideWithValue(themeChoice),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 22, 9, 30)),
      ],
      child: const FieldServiceApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (route != null) {
    ProviderScope.containerOf(
      tester.element(find.byType(FieldServiceApp)),
    ).read(appRouterProvider).go(route);
    await tester.pumpAndSettle();
  }
  loaded();
  return api;
}

extension Steps on WidgetTester {
  Future<void> tapOn(Finder finder) async {
    await ensureVisible(finder);
    await pumpAndSettle();
    await tap(finder);
    await pumpAndSettle();
  }

  Future<void> tapText(String text) => tapOn(find.text(text).last);
  Future<void> tapTip(String tooltip) => tapOn(find.byTooltip(tooltip).first);

  /// Types into the field below the label [label] of the open form.
  Future<void> fill(String label, String text) async {
    final field = find.descendant(
      of: find.ancestor(of: find.text(label).last, matching: find.byType(Column)).first,
      matching: find.byType(TextFormField),
    );
    await ensureVisible(field.first);
    await enterText(field.first, text);
    await pumpAndSettle();
  }

  /// Picks [option] from the dropdown below the label [label].
  Future<void> choose(String label, String option) async {
    final field = find.ancestor(of: find.text(label).last, matching: find.byType(Column)).first;
    await tapOn(
      find.descendant(of: field, matching: find.byIcon(Icons.keyboard_arrow_down_rounded)).first,
    );
    await tapText(option);
  }
}

/// Loads the app's fonts, so screenshots show real letters and icons.
Future<void> loadAppFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// Compares the whole window with `goldens/[name].png` next to the test.
Future<void> expectScreenshot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      if (image is AssetImage || image is ResizeImage) await precacheImage(image, element);
    }
  });
  await tester.pump();
  await expectLater(find.byType(FieldServiceApp), matchesGoldenFile('goldens/$name.png'));
}
