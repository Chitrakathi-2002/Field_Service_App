import 'dart:async';

/// Broadcasts "the session can no longer be refreshed" from the network layer to the auth state,
/// without the network layer depending on the auth feature.
class SessionEvents {
  final _expired = StreamController<void>.broadcast();

  Stream<void> get onExpired => _expired.stream;

  void notifyExpired() {
    if (!_expired.isClosed) _expired.add(null);
  }

  void dispose() => _expired.close();
}
