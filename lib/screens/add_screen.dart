import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/app_events.dart';
import '../controllers/explore_controller.dart';
import '../controllers/session_controller.dart';
import '../data/category_repository.dart';
import '../data/poi_repository.dart';
import '../models/geo_point.dart';
import '../models/poi_category.dart';
import '../models/poi_details.dart';
import '../services/location_service.dart';
import '../utils/format.dart';
import '../widgets/category_style.dart';
import '../widgets/form_widgets.dart';
import '../widgets/sign_in_prompt.dart';
import 'pick_location_screen.dart';
import 'poi_details_screen.dart';

/// Add tab: create a POI (SRS 3.2.4). Guests are asked to sign in first.
class AddScreen extends StatelessWidget {
  const AddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<SessionController, bool>(
      (session) => session.isSignedIn,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Add a place')),
      body: signedIn
          ? const AddPlaceForm()
          : const SignInPrompt(
              icon: Icons.add_location_alt_outlined,
              message: 'Sign in to add places and share photos.',
            ),
    );
  }
}

/// The form for a new POI: name, category, description and location.
class AddPlaceForm extends StatefulWidget {
  const AddPlaceForm({super.key});

  @override
  State<AddPlaceForm> createState() => _AddPlaceFormState();
}

class _AddPlaceFormState extends State<AddPlaceForm> {
  var _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  List<PoiCategory>? _categories;
  bool _categoriesFailed = false;
  int? _categoryId;
  GeoPoint? _location;
  bool _pickedOnMap = false;
  bool _locating = false;
  String? _locationMessage;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    // Fill in the phone's position if location is already allowed.
    _useMyLocation(askPermission: false);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final repository = context.read<CategoryRepository>();
    try {
      final categories = await repository.fetchAll();
      if (mounted) {
        setState(() {
          _categories = categories;
          _categoriesFailed = false;
        });
      }
    } catch (error) {
      debugPrint('Could not load categories: $error');
      if (mounted) setState(() => _categoriesFailed = true);
    }
  }

  Future<void> _useMyLocation({bool askPermission = true}) async {
    final service = context.read<LocationService>();
    if (askPermission) setState(() => _locating = true);
    final result = await service.currentLocation(askPermission: askPermission);
    if (!mounted) return;
    setState(() {
      _locating = false;
      // The silent first try never replaces a place the user already chose.
      if (result.position case final position?
          when askPermission || _location == null) {
        _location = position;
        _pickedOnMap = false;
        _locationMessage = null;
      } else if (askPermission) {
        _locationMessage = switch (result.problem) {
          LocationProblem.denied =>
            'Location permission is off. Pick the place on the map instead.',
          LocationProblem.deniedForever =>
            'Location is blocked for Snapmap. Pick the place on the map.',
          LocationProblem.serviceDisabled =>
            'Location is turned off on your phone. Pick the place on the map.',
          _ => 'Could not find your location. Pick the place on the map.',
        };
      }
    });
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.of(context).push<GeoPoint>(
      MaterialPageRoute(
        builder: (_) => PickLocationScreen(
          start: _location ?? ExploreController.defaultCenter,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _location = picked;
      _pickedOnMap = true;
      _locationMessage = null;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final location = _location;
    if (location == null) {
      setState(() => _error = 'Choose where the place is first.');
      return;
    }
    final pois = context.read<PoiRepository>();
    final events = context.read<AppEvents>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Duplicate warning: a place with a similar name within 50 m.
      final similar = await pois.findSimilar(
        name: _name.text,
        location: location,
      );
      if (similar.isNotEmpty) {
        // No spinner behind the question: the dialog is what the user sees.
        if (mounted) setState(() => _busy = false);
        final choice = mounted ? await _askAboutSimilar(similar.first) : null;
        if (choice == 'add' && mounted) setState(() => _busy = true);
        if (choice != 'add') {
          if (choice == 'open') {
            await navigator.push(
              MaterialPageRoute<void>(
                builder: (_) => PoiDetailsScreen(poiId: similar.first.id),
              ),
            );
          }
          return;
        }
      }
      final id = await pois.createPoi(
        name: _name.text,
        categoryId: _categoryId!,
        location: location,
        description: _description.text,
      );
      events.placesChanged();
      final name = _name.text.trim();
      _reset();
      messenger.showSnackBar(
        SnackBar(content: Text('$name was added to the map.')),
      );
      await navigator.push(
        MaterialPageRoute<void>(builder: (_) => PoiDetailsScreen(poiId: id)),
      );
    } catch (error) {
      debugPrint('Could not add the place: $error');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save the place. Check your internet connection.';
        });
      }
    }
  }

  Future<String?> _askAboutSimilar(SimilarPoi similar) {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Is it already on the map?'),
        content: Text(
          '"${similar.name}" is ${formatDistance(similar.distanceMeters)} '
          'from here. Is it the same place?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('open'),
            child: const Text('Show it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('add'),
            child: const Text('Add mine'),
          ),
        ],
      ),
    );
  }

  /// Clears the form for the next place. The location is kept.
  void _reset() {
    setState(() {
      _formKey = GlobalKey<FormState>();
      _name.clear();
      _description.clear();
      _categoryId = null;
      _busy = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final location = _location;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
            validator: (value) => (value?.trim().length ?? 0) < 2
                ? 'Use at least 2 characters'
                : null,
          ),
          const SizedBox(height: 8),
          _categoryField(),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Description (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text('Location', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Card.outlined(
            child: ListTile(
              leading: Icon(
                location == null
                    ? Icons.location_searching
                    : _pickedOnMap
                    ? Icons.push_pin_outlined
                    : Icons.my_location,
              ),
              title: Text(
                location == null
                    ? 'Not chosen yet'
                    : _pickedOnMap
                    ? 'Pin on the map'
                    : 'Your current location',
              ),
              subtitle: location == null
                  ? null
                  : Text(
                      '${location.latitude.toStringAsFixed(5)}, '
                      '${location.longitude.toStringAsFixed(5)}',
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy || _locating ? null : _useMyLocation,
                  icon: _locating
                      ? const ButtonSpinner()
                      : const Icon(Icons.my_location),
                  label: const Text('My location'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickOnMap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Pick on map'),
                ),
              ),
            ],
          ),
          if (_locationMessage case final message?) FormErrorText(message),
          if (_error case final error?) FormErrorText(error),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: _busy
                ? const ButtonSpinner()
                : const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add place'),
          ),
        ],
      ),
    );
  }

  Widget _categoryField() {
    final categories = _categories;
    if (categories == null) {
      if (!_categoriesFailed) return const LinearProgressIndicator();
      return Row(
        children: [
          const Expanded(child: Text('Could not load the categories.')),
          TextButton(onPressed: _loadCategories, child: const Text('Retry')),
        ],
      );
    }
    return DropdownButtonFormField<int>(
      initialValue: _categoryId,
      decoration: const InputDecoration(
        labelText: 'Category',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final category in categories)
          DropdownMenuItem(
            value: category.id,
            child: Row(
              children: [
                Icon(
                  categoryIcon(category.name),
                  color: categoryColor(category.markerHue),
                ),
                const SizedBox(width: 12),
                Text(category.name),
              ],
            ),
          ),
      ],
      onChanged: _busy ? null : (value) => setState(() => _categoryId = value),
      validator: (value) => value == null ? 'Choose a category' : null,
    );
  }
}
