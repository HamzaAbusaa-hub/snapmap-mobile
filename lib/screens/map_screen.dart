import 'package:material_ui/material_ui.dart';

/// The map tab. Google Maps will be added here in a later step.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Snapmap')),
      body: const Center(child: Text('The map will appear here')),
    );
  }
}
