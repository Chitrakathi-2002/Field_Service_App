import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/routing/app_router.dart';

UserProfile _user(UserRole role) => UserProfile(
  id: 'u1',
  name: 'Test',
  email: 't@example.com',
  mobile: '9000000000',
  role: role,
  isActive: true,
);

String? _go(AsyncValue<UserProfile?> auth, String location) {
  final uri = Uri.parse(location);
  return resolveRedirect(auth: auth, uri: uri, matchedLocation: uri.path);
}

void main() {
  const loading = AsyncLoading<UserProfile?>();
  const signedOut = AsyncData<UserProfile?>(null);
  final exec = AsyncData<UserProfile?>(_user(UserRole.fieldSalesExecutive));
  final admin = AsyncData<UserProfile?>(_user(UserRole.salesAdministrator));

  group('while the session is being restored', () {
    test('stays on splash', () => expect(_go(loading, '/splash'), isNull));
    test('holds splash until the launch animation is done', () {
      final uri = Uri.parse('/splash');
      expect(
        resolveRedirect(auth: exec, uri: uri, matchedLocation: uri.path, splashDone: false),
        isNull,
      );
      expect(resolveRedirect(auth: exec, uri: uri, matchedLocation: uri.path), '/dashboard');
    });
    test('parks a deep link on splash and remembers it', () {
      expect(_go(loading, '/customers/42'), '/splash?from=%2Fcustomers%2F42');
    });
  });

  group('signed out', () {
    test('splash goes to welcome', () => expect(_go(signedOut, '/splash'), '/welcome'));
    test('splash keeps a password-reset link and its token', () {
      final parked = _go(loading, '/reset-password?token=abc123')!;
      expect(_go(signedOut, parked), '/reset-password?token=abc123');
    });
    test('splash does not remember protected or external targets', () {
      expect(_go(signedOut, '/splash?from=%2Fcustomers%2F42'), '/welcome');
      expect(_go(signedOut, '/splash?from=%2F%2Fevil.example%2Flogin'), '/welcome');
      expect(_go(signedOut, '/splash?from=https%3A%2F%2Fevil.example%2Flogin'), '/welcome');
    });
    for (final p in ['/welcome', '/login', '/register', '/forgot-password', '/reset-password']) {
      test('$p is public', () => expect(_go(signedOut, p), isNull));
    }
    test('protected pages go to login', () {
      expect(_go(signedOut, '/dashboard'), '/login');
      expect(_go(signedOut, '/customers/42'), '/login');
      expect(_go(signedOut, '/users'), '/login');
    });
    test('an auth error counts as signed out', () {
      final err = AsyncError<UserProfile?>(Exception('x'), StackTrace.empty);
      expect(_go(err, '/dashboard'), '/login');
    });
  });

  group('signed in', () {
    test('splash returns to the remembered deep link', () {
      expect(_go(exec, '/splash?from=%2Fcustomers%2F42'), '/customers/42');
    });
    test('splash ignores unsafe or missing return targets', () {
      expect(_go(exec, '/splash'), '/dashboard');
      expect(_go(exec, '/splash?from=https%3A%2F%2Fevil.example'), '/dashboard');
      expect(_go(exec, '/splash?from=%2F%2Fevil.example'), '/dashboard');
      expect(_go(exec, '/splash?from=%2Fsplash'), '/dashboard');
    });
    test('signed-out-only pages bounce to dashboard', () {
      for (final p in ['/welcome', '/login', '/register', '/forgot-password']) {
        expect(_go(exec, p), '/dashboard', reason: p);
      }
    });
    test('reset-password stays reachable from an email link', () {
      expect(_go(exec, '/reset-password?token=abc'), isNull);
    });
    test('non-admins cannot open admin pages', () {
      expect(_go(exec, '/users'), '/dashboard');
      expect(_go(exec, '/teams'), '/dashboard');
      expect(_go(AsyncData(_user(UserRole.salesSupervisor)), '/users'), '/dashboard');
    });
    test('admins can open admin pages', () {
      expect(_go(admin, '/users'), isNull);
      expect(_go(admin, '/teams'), isNull);
    });
    test('premium admin tools are administrators only', () {
      final supervisor = AsyncData<UserProfile?>(_user(UserRole.salesSupervisor));
      for (final p in ['/admin/audit', '/admin/settings', '/admin/duplicates']) {
        expect(_go(exec, p), '/dashboard', reason: p);
        expect(_go(supervisor, p), '/dashboard', reason: p);
        expect(_go(admin, p), isNull, reason: p);
      }
    });
    test('the live map is for supervisors and administrators', () {
      expect(_go(exec, '/live-map'), '/dashboard');
      expect(_go(AsyncData(_user(UserRole.salesSupervisor)), '/live-map'), isNull);
      expect(_go(admin, '/live-map'), isNull);
    });
    test('everyone can open their own insights', () {
      for (final p in ['/analytics', '/targets', '/alerts', '/notifications']) {
        expect(_go(exec, p), isNull, reason: p);
      }
      expect(_go(exec, '/location-history?date=2026-12-22'), isNull);
    });
  });
}
