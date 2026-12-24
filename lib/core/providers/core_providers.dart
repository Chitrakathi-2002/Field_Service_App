import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../session/session_events.dart';
import '../storage/secure_storage.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) => SecureStorageService());

final sessionEventsProvider = Provider<SessionEvents>((ref) {
  final events = SessionEvents();
  ref.onDispose(events.dispose);
  return events;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final events = ref.watch(sessionEventsProvider);
  return ApiClient(storage: storage, onSessionExpired: events.notifyExpired);
});
