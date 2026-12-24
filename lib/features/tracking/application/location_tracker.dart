import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/tracking_repository.dart';

/// Duty-time location sharing.
///
/// Runs only between check-in and check-out, only after the person has consented, and only
/// in the foreground ("While using" permission). On Android a visible foreground-service
/// notification is shown for as long as it runs. Fixes are buffered on the device and
/// uploaded in batches, so a dead zone loses nothing: unsent fixes survive an app restart.
class TrackerState {
  final bool running;
  final int pending;
  final DateTime? lastFixAt;
  final DateTime? lastUploadAt;
  final bool fastMode;
  final String? problem;

  /// The person can solve [problem] by allowing location for this app.
  bool get needsPermission => problem == _refused || problem == _blocked;

  /// The latest geofence arrival without a logged visit (drives the "log visit?" prompt).
  final Map<String, dynamic>? arrival;

  const TrackerState({
    this.running = false,
    this.pending = 0,
    this.lastFixAt,
    this.lastUploadAt,
    this.fastMode = false,
    this.problem,
    this.arrival,
  });

  TrackerState copyWith({
    bool? running,
    int? pending,
    DateTime? lastFixAt,
    DateTime? lastUploadAt,
    bool? fastMode,
    String? problem,
    bool clearProblem = false,
    Map<String, dynamic>? arrival,
    bool clearArrival = false,
  }) => TrackerState(
    running: running ?? this.running,
    pending: pending ?? this.pending,
    lastFixAt: lastFixAt ?? this.lastFixAt,
    lastUploadAt: lastUploadAt ?? this.lastUploadAt,
    fastMode: fastMode ?? this.fastMode,
    problem: clearProblem ? null : (problem ?? this.problem),
    arrival: clearArrival ? null : (arrival ?? this.arrival),
  );
}

const _locationOff = 'Turn on location services to share your duty location.';
const _refused = 'Location permission was not granted.';
const _blocked = 'Location permission is blocked. Allow it for this app in system settings.';

/// Asks for location permission when needed. Returns a message when tracking cannot run.
Future<String?> ensureLocationPermission({bool ask = true}) async {
  if (!await Geolocator.isLocationServiceEnabled()) return _locationOff;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied && ask) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) return _refused;
  if (permission == LocationPermission.deniedForever) return _blocked;
  return null;
}

/// Android 13 and newer show the "On duty: location shared" notice only when notifications are
/// allowed. Sharing works either way.
Future<void> _allowDutyNotice() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  } catch (_) {
    // Without the notice, sharing is still visible on the dashboard card.
  }
}

/// One quick fix (check-in, visit, "use current location"). Null when none arrives in time.
///
/// A browser that is already following the position may answer a new request only once the
/// person moves. So it is asked for a fresh fix first; when it stays silent, nobody moved and
/// a fix up to [maxAge] old is still current.
Future<Position?> currentPositionOrNull({Duration maxAge = const Duration(minutes: 5)}) async {
  try {
    if (await ensureLocationPermission() != null) return null;
    if (!kIsWeb) {
      return await _fix(
        const LocationSettings(accuracy: LocationAccuracy.high),
        const Duration(seconds: 10),
      );
    }
    try {
      return await _fix(
        WebSettings(accuracy: LocationAccuracy.high, maximumAge: const Duration(seconds: 5)),
        const Duration(seconds: 4),
      );
    } on TimeoutException {
      return await _fix(
        WebSettings(accuracy: LocationAccuracy.high, maximumAge: maxAge),
        const Duration(seconds: 6),
      );
    }
  } catch (_) {
    return null;
  }
}

/// Timed here: the web plugin passes its own time limit on in the wrong unit.
Future<Position> _fix(LocationSettings settings, Duration limit) =>
    Geolocator.getCurrentPosition(locationSettings: settings).timeout(limit);

class LocationTracker extends Notifier<TrackerState> {
  static const _storageKey = 'tracking.pending_pings';
  static const _maxStored = 2000;
  static const _batchSize = 200;
  static const _uploadEvery = Duration(seconds: 60);
  static const _recoverEvery = Duration(seconds: 10);

  /// Inside this distance of a planned customer the interval drops to the "near" setting,
  /// so arrivals are detected promptly.
  static const _nearDistanceM = 500.0;

  StreamSubscription<Position>? _sub;
  Timer? _timer;
  Timer? _recovery;
  bool _starting = false;
  bool _asked = false;
  final _buffer = <Map<String, dynamic>>[];
  bool _uploading = false;
  TrackingStatus? _config;
  List<Geofence> _geofences = const [];
  final _distance = const Distance();

  @override
  TrackerState build() {
    ref.onDispose(_teardown);
    return const TrackerState();
  }

  TrackingRepository get _repo => ref.read(trackingRepositoryProvider);

  /// Sharing, or waiting for location to come back so it can go on.
  bool get isActive => state.running || _recovery != null;

  /// Everything the phone has to ask before a shift, one question at a time. Asked before the
  /// first position is read, because that read can bring up a location prompt of its own.
  /// A refusal is respected: the shift goes on, and the card offers "Allow".
  Future<bool> askPermissions() async {
    _asked = true;
    final problem = await ensureLocationPermission();
    if (problem == null) {
      await _allowDutyNotice();
    } else {
      state = state.copyWith(problem: problem);
    }
    return problem == null;
  }

  /// "Allow" on the duty card. A blocked permission can only be changed in the phone's settings;
  /// sharing starts by itself soon after the person comes back.
  Future<void> allowLocation() async {
    if (state.problem == _blocked) {
      await Geolocator.openAppSettings();
      return;
    }
    if (await askPermissions()) await _recover();
  }

  Future<void> start(TrackingStatus status) async {
    if (state.running || _starting || !status.trackingAllowed) return;
    _starting = true;
    try {
      await _start(status);
    } finally {
      _starting = false;
    }
  }

  Future<void> _start(TrackingStatus status) async {
    _config = status;
    // Asked at most once per run of the app, here or at check-in.
    if (!_asked) await askPermissions();
    final problem = await ensureLocationPermission(ask: false);
    if (problem != null) {
      // "Blocked" is known only right after asking; a later look reports a plain refusal.
      state = state.copyWith(problem: state.problem == _blocked ? _blocked : problem);
      _recoverWhenPossible();
      return;
    }
    await _restore();
    try {
      _geofences = await _repo.geofences();
    } catch (_) {
      _geofences = const []; // tracking still works; only the adaptive interval is lost
    }
    _listen(fast: false);
    _timer = Timer.periodic(_uploadEvery, (_) => flush());
    state = state.copyWith(running: true, pending: _buffer.length, clearProblem: true);
  }

  /// Stops sharing (check-out, consent withdrawn, sign-out). Sends what is buffered first.
  Future<void> stop({bool upload = true}) async {
    await _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
    _stopRecovery();
    if (upload) await flush();
    state = state.copyWith(running: false, fastMode: false, clearProblem: true, clearArrival: true);
  }

  /// Location was switched off, or permission is missing. The position stream ends for good on
  /// such an error, so look (without asking anything) until sharing can go on.
  void _recoverWhenPossible() {
    if (_recovery != null) return;
    late final Timer timer;
    timer = _recovery = Timer.periodic(_recoverEvery, (_) async {
      final bool ready;
      try {
        final permission = await Geolocator.checkPermission();
        ready =
            (permission == LocationPermission.whileInUse ||
                permission == LocationPermission.always) &&
            await Geolocator.isLocationServiceEnabled();
      } catch (_) {
        return;
      }
      if (ready && _recovery == timer) await _recover();
    });
  }

  Future<void> _recover() async {
    if (_recovery == null) return;
    _stopRecovery();
    if (state.running) {
      _listen(fast: state.fastMode);
    } else {
      await start(_config!);
    }
  }

  void _stopRecovery() {
    _recovery?.cancel();
    _recovery = null;
  }

  void dismissArrival() => state = state.copyWith(clearArrival: true);

  void _listen({required bool fast}) {
    _sub?.cancel();
    final cfg = _config!;
    final interval = fast ? cfg.nearCustomerIntervalSeconds : cfg.intervalSeconds;
    _sub = Geolocator.getPositionStream(
      locationSettings: _settings(interval, fast ? 10 : cfg.distanceFilterM),
    ).listen(_onPosition, onError: _onError);
    state = state.copyWith(fastMode: fast);
  }

  LocationSettings _settings(int intervalSeconds, int distanceFilterM) {
    if (kIsWeb) {
      return LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterM);
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterM,
        intervalDuration: Duration(seconds: intervalSeconds),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'On duty: location shared',
          notificationText: 'Your company sees your location until you check out.',
          notificationChannelName: 'Duty location',
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
      TargetPlatform.iOS => AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterM,
        activityType: ActivityType.otherNavigation,
        // "While using" only: no background location mode is declared (see Info.plist).
        allowBackgroundLocationUpdates: false,
      ),
      _ => LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterM),
    };
  }

  void _onError(Object e) {
    _sub?.cancel();
    _sub = null;
    state = state.copyWith(
      problem: e is LocationServiceDisabledException
          ? _locationOff
          : 'No location right now. Trying again.',
    );
    _recoverWhenPossible();
  }

  void _onPosition(Position p) {
    _buffer.add({
      'recorded_at': p.timestamp.toUtc().toIso8601String(),
      'lat': p.latitude,
      'lng': p.longitude,
      'accuracy_m': p.accuracy,
      if (p.speed >= 0) 'speed_mps': p.speed,
      'is_mocked': p.isMocked,
    });
    if (_buffer.length > _maxStored) _buffer.removeRange(0, _buffer.length - _maxStored);
    state = state.copyWith(lastFixAt: DateTime.now(), pending: _buffer.length, clearProblem: true);
    _persist();
    _adaptInterval(LatLng(p.latitude, p.longitude));
    if (_buffer.length >= 20) flush();
  }

  void _adaptInterval(LatLng here) {
    if (_config == null || _geofences.isEmpty) return;
    final near = _geofences.any(
      (g) => g.plannedToday && _distance.as(LengthUnit.Meter, here, g.point) <= _nearDistanceM,
    );
    if (near != state.fastMode) _listen(fast: near);
  }

  Future<void> flush() async {
    if (_uploading || _buffer.isEmpty) return;
    _uploading = true;
    try {
      while (_buffer.isNotEmpty) {
        final batch = _buffer.take(_batchSize).toList();
        final result = await _repo.uploadPings(batch);
        _buffer.removeRange(0, batch.length);
        if (result.reason == 'not_on_duty' || result.reason == 'no_consent') {
          // The server decides; stop collecting instead of piling up rejected fixes.
          _buffer.clear();
          await _sub?.cancel();
          _sub = null;
          _timer?.cancel();
          _stopRecovery();
          state = state.copyWith(running: false, pending: 0);
          break;
        }
        final unlogged = result.arrivals.where((a) => a['has_visit'] != true).toList();
        state = state.copyWith(
          lastUploadAt: DateTime.now(),
          pending: _buffer.length,
          clearProblem: true,
          arrival: unlogged.isEmpty ? null : unlogged.last,
        );
      }
    } catch (_) {
      // Offline or server busy: keep the fixes and try again on the next tick.
      state = state.copyWith(pending: _buffer.length);
    } finally {
      _uploading = false;
      await _persist();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_buffer));
    } catch (_) {
      // Storage is best effort; the in-memory buffer still uploads.
    }
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final saved = (jsonDecode(raw) as List).whereType<Map<String, dynamic>>();
      _buffer
        ..clear()
        ..addAll(saved);
    } catch (_) {
      _buffer.clear();
    }
  }

  void _teardown() {
    _sub?.cancel();
    _timer?.cancel();
    _stopRecovery();
  }
}

final locationTrackerProvider = NotifierProvider<LocationTracker, TrackerState>(
  LocationTracker.new,
);
