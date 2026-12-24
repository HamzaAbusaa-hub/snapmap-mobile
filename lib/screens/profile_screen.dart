import 'package:material_ui/material_ui.dart';

/// The user's profile. Sign-in and profile data come later.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: const Center(child: Text('Your profile will appear here')),
    );
  }
}
