import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:snapmap/app.dart';
import 'package:snapmap/data/category_repository.dart';
import 'package:snapmap/models/poi_category.dart';

/// Returns fixed categories (or fails) instead of calling Supabase.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({this.fail = false});

  final bool fail;

  @override
  Future<List<PoiCategory>> fetchAll() async {
    if (fail) throw Exception('offline');
    return const [
      PoiCategory(id: 1, name: 'Nature', markerHue: 120),
      PoiCategory(id: 4, name: 'Food', markerHue: 0),
    ];
  }
}

Widget buildApp(CategoryRepository repository) {
  return Provider<CategoryRepository>.value(
    value: repository,
    child: const SnapmapApp(),
  );
}

void main() {
  testWidgets('home screen shows the three tabs', (WidgetTester tester) async {
    await tester.pumpWidget(buildApp(FakeCategoryRepository()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('tapping a tab opens its screen', (WidgetTester tester) async {
    await tester.pumpWidget(buildApp(FakeCategoryRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 2);
    expect(find.text('Your profile will appear here'), findsOneWidget);
  });

  testWidgets('Explore shows the categories as filter chips', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildApp(FakeCategoryRepository()));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilterChip, 'Nature'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Food'), findsOneWidget);

    await tester.tap(find.text('Nature'));
    await tester.pump();

    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Nature'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('Explore offers Retry when loading fails', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildApp(FakeCategoryRepository(fail: true)));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
  });
}
