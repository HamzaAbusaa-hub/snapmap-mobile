import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('the first launch asks for the location, then shows the tabs', (
    tester,
  ) async {
    usePhoneScreen(tester);
    final onboarding = FakeOnboardingStore(isDone: false);
    final location = FakeLocationService();
    await tester.pumpWidget(
      buildTestApp(onboarding: onboarding, location: location),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Snapmap'), findsOneWidget);

    await tester.tap(find.text('Allow location'));
    await tester.pumpAndSettle();

    expect(location.askPermissionCalls.first, isTrue);
    expect(onboarding.isDone, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('"Not now" shows the tabs without asking', (tester) async {
    usePhoneScreen(tester);
    final onboarding = FakeOnboardingStore(isDone: false);
    final location = FakeLocationService();
    await tester.pumpWidget(
      buildTestApp(onboarding: onboarding, location: location),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(location.askPermissionCalls, isNot(contains(true)));
    expect(onboarding.isDone, isTrue);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
