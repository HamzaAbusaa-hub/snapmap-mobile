import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapmap/app.dart';

void main() {
  testWidgets('home screen shows the three tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const SnapmapApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('tapping a tab opens its screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SnapmapApp());

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 2);
    expect(find.text('Your profile will appear here'), findsOneWidget);
  });
}
