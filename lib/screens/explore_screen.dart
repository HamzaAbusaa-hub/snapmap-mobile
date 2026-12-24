import 'package:material_ui/material_ui.dart';

/// The Explore tab: the map with nearby POIs, search and filters.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Snapmap')),
      body: const Center(child: Text('The map will appear here')),
    );
  }
}
