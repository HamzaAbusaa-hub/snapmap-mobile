import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config/env.dart';
import 'data/category_repository.dart';
import 'data/poi_repository.dart';
import 'screens/explore_screen.dart';
import 'services/location_service.dart';
import 'widgets/poi_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isConfigured) {
    runApp(const MissingConfigApp());
    return;
  }

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  final client = Supabase.instance.client;
  runApp(
    MultiProvider(
      providers: [
        Provider<CategoryRepository>(
          create: (_) => SupabaseCategoryRepository(client),
        ),
        Provider<PoiRepository>(create: (_) => SupabasePoiRepository(client)),
        Provider<LocationService>(
          create: (_) => const GeolocatorLocationService(),
        ),
        Provider<ExploreMapBuilder>.value(
          value: (explore, bottomFraction) =>
              PoiMap(explore: explore, bottomFraction: bottomFraction),
        ),
      ],
      child: const SnapmapApp(),
    ),
  );
}

/// Shown when the app is started without env.json, so the problem is clear.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Missing configuration.\n\n'
              'Copy env.example.json to env.json, add the Supabase URL and '
              'publishable key, then run:\n'
              'flutter run --dart-define-from-file=env.json',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
