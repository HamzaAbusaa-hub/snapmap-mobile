import 'package:flutter_test/flutter_test.dart';
import 'package:snapmap/controllers/explore_controller.dart';
import 'package:snapmap/services/location_service.dart';

import 'support/fakes.dart';

void main() {
  test('uses the phone position when it is found', () async {
    final pois = FakePoiRepository();
    final explore = ExploreController(
      categories: FakeCategoryRepository(),
      pois: pois,
      location: FakeLocationService(),
    );

    await explore.start();

    expect(explore.hasUserLocation, isTrue);
    expect(explore.locationProblem, isNull);
    expect(pois.lastQuery.center, testPhonePosition);
    expect(explore.pois, hasLength(2));
  });

  test('loads 20 places at a time and the rest with loadMore', () async {
    final pois = FakePoiRepository(
      pois: [
        for (var i = 0; i < 25; i++)
          testPoi('Place $i', distanceMeters: 100.0 + i),
      ],
    );
    final explore = ExploreController(
      categories: FakeCategoryRepository(),
      pois: pois,
      location: FakeLocationService(),
    );

    await explore.start();
    expect(explore.pois, hasLength(20));
    expect(explore.hasMore, isTrue);

    await explore.loadMore();
    expect(pois.lastQuery.offset, 20);
    expect(explore.pois, hasLength(25));
    expect(explore.hasMore, isFalse);
  });

  test('selectPoi remembers the place shown on the map', () async {
    final explore = ExploreController(
      categories: FakeCategoryRepository(),
      pois: FakePoiRepository(),
      location: FakeLocationService(),
    );
    await explore.start();

    explore.selectPoi(explore.pois.last);
    expect(explore.selectedPoi?.name, 'Shawarma Corner');

    explore.selectPoi(null);
    expect(explore.selectedPoi, isNull);
  });

  test('a slow old answer does not replace a newer search', () async {
    final pois = ControlledPoiRepository();
    final explore = ExploreController(
      categories: FakeCategoryRepository(),
      pois: pois,
      location: FakeLocationService(),
    );

    final firstSearch = explore.start();
    await Future<void>.delayed(Duration.zero);
    expect(pois.requests, hasLength(1));

    // The user taps Food before the first answer arrives.
    final foodSearch = explore.toggleCategory(4);
    expect(pois.requests, hasLength(2));

    pois.requests[1].$2.complete([testPoi('Shawarma Corner', categoryId: 4)]);
    await foodSearch;
    pois.requests[0].$2.complete([testPoi('Campus Garden')]);
    await firstSearch;

    expect(explore.pois.map((poi) => poi.name), ['Shawarma Corner']);
  });

  test(
    'checks the location again after the user visits the settings',
    () async {
      final pois = FakePoiRepository();
      final location = FakeLocationService(
        const LocationResult.failed(LocationProblem.serviceDisabled),
      );
      final explore = ExploreController(
        categories: FakeCategoryRepository(),
        pois: pois,
        location: location,
      );

      await explore.start();
      expect(explore.locationProblem, LocationProblem.serviceDisabled);
      expect(pois.lastQuery.center, ExploreController.defaultCenter);

      await explore.useMyLocation();
      expect(location.openedSettings, [LocationProblem.serviceDisabled]);

      // The user turns on location in the settings and comes back.
      location.result = const LocationResult.found(testPhonePosition);
      await explore.onAppResumed();

      expect(location.askPermissionCalls, [false, false]);
      expect(explore.locationProblem, isNull);
      expect(pois.lastQuery.center, testPhonePosition);
    },
  );
}
