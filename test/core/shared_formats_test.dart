import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/formatting/dates.dart';
import 'package:field_service_app/core/network/json.dart';
import 'package:field_service_app/core/validation/validators.dart';

void main() {
  test('date and time patterns', () {
    final when = DateTime(2026, 2, 5, 13, 4, 9);
    expect(DateFormats.day.format(when), '5 Feb 2026');
    expect(DateFormats.dayMonth.format(when), '5 Feb');
    expect(DateFormats.weekdayDay.format(when), 'Thu, 5 Feb 2026');
    expect(DateFormats.weekday.format(when), 'Thursday');
    expect(DateFormats.month.format(when), 'Feb');
    expect(DateFormats.monthYear.format(when), 'February 2026');
    expect(DateFormats.time.format(when), '1:04 PM');
    expect(DateFormats.dayMonthTime.format(when), '5 Feb, 1:04 PM');
    expect(DateFormats.dayTime.format(when), '5 Feb 2026, 1:04 PM');
    expect(DateFormats.dayTimeSeconds.format(when), '5 Feb 2026, 1:04:09 PM');
  });

  test('dates and times sent to the API', () {
    final when = DateTime(2026, 2, 5, 9, 4, 59);
    expect(isoDate(when), '2026-02-05');
    expect(isoMinute(when), '09:04:00');
  });

  test('minimum length ignores spaces around the text', () {
    final check = Validators.minLength(3, 'Too short');
    expect(check(null), 'Too short');
    expect(check(''), 'Too short');
    expect(check('  ab  '), 'Too short');
    expect(check(' abc '), isNull);
  });

  test('positive number', () {
    final check = Validators.positiveNumber('Enter valid amount');
    for (final bad in [null, '', 'abc', '0', '-1', '1.2.3']) {
      expect(check(bad), 'Enter valid amount', reason: '$bad');
    }
    expect(check('0.5'), isNull);
    expect(check(' 12 '), isNull);
  });

  test('something must be chosen', () {
    final check = Validators.chosen<String>('Choose a product');
    expect(check(null), 'Choose a product');
    expect(check('TH-40'), isNull);
  });
}
