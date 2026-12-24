import 'dart:async';

import 'package:field_service_app/features/tracking/application/location_tracker.dart';
import 'package:field_service_app/features/tracking/data/tracking_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A phone whose location switch can be turned on and off.
class _Phone extends GeolocatorPlatform {
  bool locationOn = true;
  LocationPermission permission = LocationPermission.whileInUse;

  /// What the person answers, one entry per question.
  final answers = <LocationPermission>[];
  int questions = 0;
  int settingsOpened = 0;
  StreamController<Position>? _fixes;
  int streams = 0;

  void switchOff() {
    locationOn = false;
    _fixes?.addError(const LocationServiceDisabledException());
  }

  void moveTo(double lat) => _fixes!.add(
    Position(
      latitude: lat,
      longitude: 73.8,
      timestamp: DateTime(2026, 12, 24, 11),
      accuracy: 8,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    ),
  );

  @override
  Future<bool> isLocationServiceEnabled() async => locationOn;

  @override
  Future<LocationPermission> checkPermission() async =>
      // As on Android: a permanent refusal is reported only in answer to a question.
      permission == LocationPermission.deniedForever ? LocationPermission.denied : permission;

  @override
  Future<LocationPermission> requestPermission() async {
    questions++;
    return permission = answers.removeAt(0);
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    streams++;
    return (_fixes = StreamController<Position>()).stream;
  }
}

class _Repo implements TrackingRepository {
  @override
  Future<List<Geofence>> geofences() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _onDuty = TrackingStatus(
  policyVersion: 'v1',
  consentGranted: true,
  onDuty: true,
  trackingAllowed: true,
  intervalSeconds: 300,
  nearCustomerIntervalSeconds: 30,
  distanceFilterM: 100,
  maxAccuracyM: 50,
);

Future<WidgetRef> _pump(WidgetTester tester) async {
  late WidgetRef ref;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [trackingRepositoryProvider.overrideWithValue(_Repo())],
      child: Consumer(
        builder: (_, r, _) {
          ref = r;
          r.watch(locationTrackerProvider);
          return const SizedBox();
        },
      ),
    ),
  );
  return ref;
}

void main() {
  testWidgets('sharing goes on by itself once location is switched on again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final phone = _Phone();
    GeolocatorPlatform.instance = phone;
    final ref = await _pump(tester);
    TrackerState state() => ref.read(locationTrackerProvider);
    final tracker = ref.read(locationTrackerProvider.notifier);

    // Off at check-in: nothing is shared, and the card says why.
    phone.locationOn = false;
    await tracker.start(_onDuty);
    expect(state().running, isFalse);
    expect(state().problem, contains('Turn on location'));
    await tester.pump(const Duration(seconds: 30));
    expect(phone.streams, 0);

    phone.locationOn = true;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(state().running, isTrue);
    expect(state().problem, isNull);

    // Switched off and on in the middle of the day.
    phone.switchOff();
    await tester.pump();
    expect(state().problem, contains('Turn on location'));
    phone.locationOn = true;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    phone.moveTo(18.5);
    await tester.pump();
    expect(state().problem, isNull);
    expect(state().pending, 1);
    expect(phone.streams, 2);

    // After check-out nothing starts again.
    phone.switchOff();
    await tester.pump();
    await tracker.stop(upload: false);
    phone.locationOn = true;
    await tester.pump(const Duration(minutes: 1));
    expect(phone.streams, 2);
    expect(tracker.isActive, isFalse);
  });

  testWidgets('a refused permission is asked once, and "Allow" on the card starts sharing', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final phone = _Phone()
      ..permission = LocationPermission.denied
      ..answers.addAll([LocationPermission.denied, LocationPermission.deniedForever]);
    GeolocatorPlatform.instance = phone;
    final ref = await _pump(tester);
    TrackerState state() => ref.read(locationTrackerProvider);
    final tracker = ref.read(locationTrackerProvider.notifier);

    // Check-in asks; starting to share right after it does not ask a second time.
    expect(await tracker.askPermissions(), isFalse);
    await tracker.start(_onDuty);
    await tester.pump(const Duration(minutes: 1));
    expect(phone.questions, 1);
    expect(state().running, isFalse);
    expect(state().needsPermission, isTrue);

    // Refused for good: from now on only the phone's settings can change it.
    await tracker.allowLocation();
    expect(phone.questions, 2);
    expect(phone.settingsOpened, 0);
    await tracker.allowLocation();
    expect(phone.questions, 2);
    expect(phone.settingsOpened, 1);

    phone.permission = LocationPermission.whileInUse;
    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(state().running, isTrue);
    expect(state().needsPermission, isFalse);
    expect(phone.questions, 2);
    phone.switchOff();
    await tester.pump();
    await tracker.stop(upload: false);
  });

  testWidgets('allowing at the second question starts sharing at once', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final phone = _Phone()
      ..permission = LocationPermission.denied
      ..answers.addAll([LocationPermission.denied, LocationPermission.whileInUse]);
    GeolocatorPlatform.instance = phone;
    final ref = await _pump(tester);
    final tracker = ref.read(locationTrackerProvider.notifier);
    await tracker.askPermissions();
    await tracker.start(_onDuty);
    await tracker.allowLocation();
    await tester.pump();
    expect(ref.read(locationTrackerProvider).running, isTrue);
    expect(ref.read(locationTrackerProvider).problem, isNull);
    phone.switchOff();
    await tester.pump();
    await tracker.stop(upload: false);
  });
}
