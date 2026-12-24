import 'package:material_ui/material_ui.dart';

/// The Add tab: create a POI or upload photos (sign-in required).
class AddScreen extends StatelessWidget {
  const AddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Share a place')),
      body: const Center(child: Text('Create a POI or upload photos here')),
    );
  }
}
