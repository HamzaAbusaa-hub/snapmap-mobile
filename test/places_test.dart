import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapmap/data/auth_repository.dart';
import 'package:snapmap/data/profile_repository.dart';
import 'package:snapmap/data/report_repository.dart';
import 'package:snapmap/models/poi_details.dart';

import 'support/fakes.dart';

void main() {
  late FakePoiRepository pois;
  late FakePostRepository posts;
  late FakeReportRepository reports;
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;

  setUp(() {
    pois = FakePoiRepository();
    posts = FakePostRepository();
    reports = FakeReportRepository();
    profiles = FakeProfileRepository(
      profiles: {
        testUserId: const Profile(id: testUserId, displayName: 'Hamza'),
      },
    );
    auth = FakeAuthRepository(
      profiles: profiles,
      signedIn: const SignedInUser(id: testUserId, email: 'hamza@example.com'),
    );
  });

  Future<void> openApp(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      buildTestApp(
        pois: pois,
        posts: posts,
        reports: reports,
        auth: auth,
        profiles: profiles,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillPlaceForm(WidgetTester tester, String name) async {
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), name);
    await tester.tap(find.text('Category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
  }

  testWidgets('a registered user adds a place and sees its page', (
    tester,
  ) async {
    await openApp(tester);
    await fillPlaceForm(tester, 'Falafel Stand');
    // The phone's position was filled in by itself.
    expect(find.text('Your current location'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add place'));
    await tester.pumpAndSettle();

    expect(pois.createdNames, ['Falafel Stand']);
    expect(find.text('Falafel Stand was added to the map.'), findsOneWidget);
    expect(find.text('Added by Hamza · 24 Dec 2026'), findsOneWidget);
    expect(
      find.text('No photos yet. Be the first to share one!'),
      findsOneWidget,
    );
  });

  testWidgets('a similar place nearby is shown before adding', (tester) async {
    pois.similar = [
      const SimilarPoi(id: 'x', name: 'Falafel Stand', distanceMeters: 12),
    ];
    await openApp(tester);
    await fillPlaceForm(tester, 'Falafel stand');

    await tester.tap(find.widgetWithText(FilledButton, 'Add place'));
    await tester.pumpAndSettle();
    expect(find.text('Is it already on the map?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(pois.createdNames, isEmpty);
  });

  testWidgets('tapping a place in the list opens its page', (tester) async {
    await openApp(tester);

    await tester.tap(find.text('Campus Garden'));
    await tester.pumpAndSettle();

    expect(find.text('Added by Hamza · 24 Dec 2026'), findsOneWidget);
    expect(find.text('350 m away'), findsOneWidget);
    expect(find.text('Upload photos here'), findsOneWidget);
  });

  testWidgets('uploading photos shows them on the place page', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('Campus Garden'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload photos here'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 10 photos'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Caption (optional)'),
      'Morning walk',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Share'));
    await tester.pumpAndSettle();

    expect(posts.created.single.photoPaths, hasLength(2));
    expect(posts.created.single.caption, 'Morning walk');
    expect(find.text('Your 2 photos were shared.'), findsOneWidget);
    expect(
      find.text('No photos yet. Be the first to share one!'),
      findsNothing,
    );
  });

  testWidgets('a place can be reported once', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('Campus Garden'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Report this place'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam'));
    await tester.pumpAndSettle();
    expect(find.text('Thanks, we received your report.'), findsOneWidget);
    expect(reports.reports.single.$1, ReportReason.spam);

    await tester.tap(find.byTooltip('Report this place'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wrong location'));
    await tester.pumpAndSettle();
    expect(find.text('You already reported this.'), findsOneWidget);
  });

  testWidgets('guests are asked to sign in before uploading', (tester) async {
    auth = FakeAuthRepository(profiles: profiles);
    await openApp(tester);
    await tester.tap(find.text('Campus Garden'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Report this place'), findsNothing);
    await tester.tap(find.text('Sign in to share photos'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('searching sends the name to the database', (tester) async {
    await openApp(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'garden');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(pois.lastQuery.search, 'garden');
  });
}
