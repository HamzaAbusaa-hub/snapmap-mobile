import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/session_controller.dart';
import '../widgets/sign_in_prompt.dart';

/// Add tab: create a POI. Guests are asked to sign in first.
class AddScreen extends StatelessWidget {
  const AddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<SessionController, bool>(
      (session) => session.isSignedIn,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Share a place')),
      body: signedIn
          ? const Center(child: Text('Create a POI or upload photos here'))
          : const SignInPrompt(
              icon: Icons.add_location_alt_outlined,
              message: 'Sign in to add places and share photos.',
            ),
    );
  }
}
