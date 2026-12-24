import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'controllers/app_events.dart';
import 'controllers/session_controller.dart';
import 'data/auth_repository.dart';
import 'data/profile_repository.dart';
import 'screens/auth/new_password_screen.dart';
import 'screens/home_screen.dart';

/// The app: theme, the signed-in session, and the first screen.
class SnapmapApp extends StatelessWidget {
  const SnapmapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => SessionController(
            auth: context.read<AuthRepository>(),
            profiles: context.read<ProfileRepository>(),
          )..start(),
        ),
        ChangeNotifierProvider(create: (_) => AppEvents()),
      ],
      child: MaterialApp(
        title: 'Snapmap',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
        home: const _StartScreen(),
      ),
    );
  }
}

/// The tabs, or the new-password screen after a reset link was opened.
class _StartScreen extends StatelessWidget {
  const _StartScreen();

  @override
  Widget build(BuildContext context) {
    final needsNewPassword = context.select<SessionController, bool>(
      (session) => session.needsNewPassword,
    );
    return needsNewPassword ? const NewPasswordScreen() : const HomeScreen();
  }
}
