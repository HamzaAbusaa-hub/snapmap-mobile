import 'package:material_ui/material_ui.dart';

/// The list of places near the user. Filled with real data later.
class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby places')),
      body: const Center(child: Text('Places near you will appear here')),
    );
  }
}
