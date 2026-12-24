import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapmap/controllers/explore_controller.dart';
import 'package:snapmap/services/location_service.dart';

import 'support/fakes.dart';

Future<void> openApp(
  WidgetTester tester, {
  FakeCategoryRepository? categories,
  FakePoiRepository? pois,
  FakeLocationService? location,
}) async {
  usePhoneScreen(tester);
  await tester.pumpWidget(
    buildTestApp(categories: categories, pois: pois, location: location),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists the places near the phone', (tester) async {
    final pois = FakePoiRepository();
    await openApp(tester, pois: pois);

    expect(find.text('2 places'), findsOneWidget);
    expect(find.text('Campus Garden'), findsOneWidget);
    expect(find.text('Nature · 350 m · 3 photos'), findsOneWidget);
    expect(find.text('Food · 1.2 km · 1 photo'), findsOneWidget);
    expect(pois.lastQuery.center, testPhonePosition);
    expect(pois.lastQuery.radiusMeters, 10000);
  });

  testWidgets('searches around Amman when location permission is denied', (
    tester,
  ) async {
    final pois = FakePoiRepository();
    await openApp(
      tester,
      pois: pois,
      location: FakeLocationService(
        const LocationResult.failed(LocationProblem.denied),
      ),
    );

    expect(find.textContaining('Showing places around Amman'), findsOneWidget);
    expect(pois.lastQuery.center, ExploreController.defaultCenter);
  });

  testWidgets('Allow asks for permission again and searches near the phone', (
    tester,
  ) async {
    final pois = FakePoiRepository();
    final location = FakeLocationService(
      const LocationResult.failed(LocationProblem.denied),
    );
    await openApp(tester, pois: pois, location: location);

    location.result = const LocationResult.found(testPhonePosition);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Showing places around Amman'), findsNothing);
    // Explore only checks at start; the button asks.
    expect(location.askPermissionCalls, [false, true]);
    expect(pois.lastQuery.center, testPhonePosition);
  });

  testWidgets('blocked permission opens the app settings', (tester) async {
    final location = FakeLocationService(
      const LocationResult.failed(LocationProblem.deniedForever),
    );
    await openApp(tester, location: location);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(location.openedSettings, [LocationProblem.deniedForever]);
  });

  testWidgets('a category chip filters the list', (tester) async {
    final pois = FakePoiRepository();
    await openApp(tester, pois: pois);

    await tester.tap(find.widgetWithText(FilterChip, 'Food'));
    await tester.pumpAndSettle();

    expect(pois.lastQuery.categoryIds, {4});
    expect(find.text('Campus Garden'), findsNothing);
    expect(find.text('Shawarma Corner'), findsOneWidget);
  });

  testWidgets('choosing a smaller radius searches again', (tester) async {
    final pois = FakePoiRepository();
    await openApp(tester, pois: pois);

    await tester.tap(find.text('10 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 km').last);
    await tester.pumpAndSettle();

    expect(pois.lastQuery.radiusMeters, 1000);
    expect(find.text('Campus Garden'), findsOneWidget);
    expect(find.text('Shawarma Corner'), findsNothing);
  });

  testWidgets('shows an error with Retry when places fail to load', (
    tester,
  ) async {
    final pois = FakePoiRepository(fail: true);
    await openApp(tester, pois: pois);

    expect(
      find.text('Could not load places. Check your internet connection.'),
      findsOneWidget,
    );

    pois.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Campus Garden'), findsOneWidget);
  });

  testWidgets('shows Retry when categories fail to load', (tester) async {
    await openApp(tester, categories: FakeCategoryRepository(fail: true));

    expect(find.text('Could not load categories.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Campus Garden'), findsOneWidget);
  });

  testWidgets('tapping a place in the list shows it on the map', (
    tester,
  ) async {
    await openApp(tester);
    expect(find.text('Map: no place'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Shawarma Corner'),
        matching: find.byTooltip('Show on map'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Map: Shawarma Corner'), findsOneWidget);
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Shawarma Corner'),
    );
    expect(tile.selected, isTrue);
  });

  testWidgets('offers a bigger radius when nothing is found', (tester) async {
    final pois = FakePoiRepository(pois: []);
    await openApp(tester, pois: pois);

    expect(find.text('No places found within 10 km.'), findsOneWidget);

    await tester.tap(find.text('Search within 25 km'));
    await tester.pumpAndSettle();

    expect(pois.lastQuery.radiusMeters, 25000);
  });
}
