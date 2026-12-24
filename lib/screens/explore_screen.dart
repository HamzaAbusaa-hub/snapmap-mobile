import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/category_repository.dart';
import '../models/poi_category.dart';

/// The Explore tab: the map with nearby POIs, search and filters.
/// For now it shows the category filter chips loaded from Supabase.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late Future<List<PoiCategory>> _categories;
  final Set<int> _selectedCategoryIds = {};

  @override
  void initState() {
    super.initState();
    _categories = _loadCategories();
  }

  Future<List<PoiCategory>> _loadCategories() {
    return context.read<CategoryRepository>().fetchAll();
  }

  void _retry() {
    setState(() {
      _categories = _loadCategories();
    });
  }

  void _toggleCategory(int id, bool selected) {
    setState(() {
      if (selected) {
        _selectedCategoryIds.add(id);
      } else {
        _selectedCategoryIds.remove(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Snapmap')),
      body: Column(
        children: [
          FutureBuilder<List<PoiCategory>>(
            future: _categories,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return _LoadError(onRetry: _retry);
              }
              return _CategoryChips(
                categories: snapshot.data!,
                selectedIds: _selectedCategoryIds,
                onToggle: _toggleCategory,
              );
            },
          ),
          const Expanded(
            child: Center(child: Text('The map will appear here')),
          ),
        ],
      ),
    );
  }
}

/// A horizontal row of filter chips, one per category.
class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<PoiCategory> categories;
  final Set<int> selectedIds;
  final void Function(int id, bool selected) onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          return FilterChip(
            label: Text(category.name),
            selected: selectedIds.contains(category.id),
            onSelected: (selected) => onToggle(category.id, selected),
          );
        },
      ),
    );
  }
}

/// Shown when the categories could not be loaded (for example, offline).
class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.wifi_off),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Could not load categories. Check your internet connection.',
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
