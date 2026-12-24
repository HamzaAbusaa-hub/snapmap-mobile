import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';

/// The root widget of the app: its name, colours and first screen.
class SnapmapApp extends StatelessWidget {
  const SnapmapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snapmap',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const HomeScreen(),
    );
  }
}
