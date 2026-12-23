import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/public/application/splash_controller.dart';
import 'package:field_service_app/features/public/presentation/splash_screen.dart';

class _SignedOut extends AuthNotifier {
  @override
  Future<UserProfile?> build() async => null;
}

Future<ProviderContainer> _start(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(_SignedOut.new)],
      child: const FieldServiceApp(),
    ),
  );
  return ProviderScope.containerOf(tester.element(find.byType(FieldServiceApp)));
}

void main() {
  testWidgets('full animation finishes within the 3 s budget, then leaves the splash', (
    tester,
  ) async {
    final container = await _start(tester);
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2000));
    expect(container.read(splashDoneProvider), isFalse);

    await tester.pump(const Duration(milliseconds: 1000)); // 3.0 s in total
    expect(container.read(splashDoneProvider), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('"remove animations" shortens the splash to a quick fade', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final container = await _start(tester);
    await tester.pump(const Duration(milliseconds: 700));
    expect(container.read(splashDoneProvider), isTrue);
  });
}
