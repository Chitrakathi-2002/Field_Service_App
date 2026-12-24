import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

/// Indian-grouped rupee amount: 125000.5 -> ₹1,25,000.50.
String formatInr(num amount) => _inr.format(amount);
