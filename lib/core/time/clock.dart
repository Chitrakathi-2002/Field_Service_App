import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time, injectable so tests (and golden images) do not depend on the wall clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
