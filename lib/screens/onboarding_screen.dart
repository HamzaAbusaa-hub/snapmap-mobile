import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/location_service.dart';
import '../services/onboarding_store.dart';

/// Shown on the first launch (SRS 2.1.2 and 3.2.1.1): what Snapmap does, and why it asks
/// for the location "while using the app".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onFinished, super.key});

  /// Called when the user is done, to show the app.
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _busy = false;

  Future<void> _finish({required bool askLocation}) async {
    final location = context.read<LocationService>();
    final store = context.read<OnboardingStore>();
    setState(() => _busy = true);
    // Shows Android's permission dialog. The answer is remembered by
    // Android; Explore reads it when it opens.
    if (askLocation) await location.currentLocation(askPermission: true);
    await store.markDone();
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.travel_explore, size: 96, color: colors.primary),
              const SizedBox(height: 24),
              Text(
                'Welcome to Snapmap',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                'Find beautiful places near you, see the photos people took '
                'there, and share your own.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              Card.filled(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.my_location, color: colors.primary),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Snapmap uses your location while you use the app '
                          'to show the places around you. Your location is '
                          'never shown to other people.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _busy ? null : () => _finish(askLocation: true),
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('Allow location'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => _finish(askLocation: false),
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
