import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapmap/data/auth_repository.dart';
import 'package:snapmap/data/profile_repository.dart';

import 'support/fakes.dart';

void main() {
  late FakeProfileRepository profiles;
  late FakeAuthRepository auth;

  setUp(() {
    profiles = FakeProfileRepository(
      profiles: {
        testUserId: const Profile(id: testUserId, displayName: 'Hamza'),
      },
    );
    auth = FakeAuthRepository(profiles: profiles);
  });

  Future<void> openProfileTab(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(buildTestApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
  }

  Future<void> signIn(
    WidgetTester tester, {
    String password = testPassword,
  }) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'hamza@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      password,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('a guest can sign in from the Profile tab', (tester) async {
    await openProfileTab(tester);
    await signIn(tester);

    expect(find.text('Hamza'), findsOneWidget);
    expect(find.text('hamza@example.com'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('a wrong password shows an error', (tester) async {
    await openProfileTab(tester);
    await signIn(tester, password: 'wrong-password');

    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('sign up checks the form, then signs the user in', (
    tester,
  ) async {
    profiles.profiles.clear();
    await openProfileTab(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Create an account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Display name'),
      'Saed',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'saed@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'longpassword',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Repeat password'),
      'longpassword',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Snapmap, Saed!'), findsOneWidget);
    expect(find.text('Saed'), findsOneWidget);
  });

  testWidgets('signing out shows the sign-in prompt again', (tester) async {
    await openProfileTab(tester);
    await signIn(tester);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(
      find.text('Sign in to see your profile and the photos you shared.'),
      findsOneWidget,
    );
  });

  testWidgets('deleting the account asks first, then signs out', (
    tester,
  ) async {
    await openProfileTab(tester);
    await signIn(tester);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();

    expect(profiles.deletedUsers, [testUserId]);
    expect(find.text('Your account was deleted.'), findsOneWidget);
  });

  testWidgets('a password reset link asks for a new password', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(buildTestApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    auth.openResetLink();
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'New password'),
      'brand-new-pass',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Repeat new password'),
      'brand-new-pass',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
    await tester.pumpAndSettle();

    expect(auth.password, 'brand-new-pass');
    expect(find.text('Your password was changed.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('the Add tab asks guests to sign in', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(buildTestApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(
      find.text('Sign in to add places and share photos.'),
      findsOneWidget,
    );
  });

  test('AuthFailure shows its message', () {
    expect(
      const AuthFailure('Wrong email or password.').toString(),
      'Wrong email or password.',
    );
  });
}
