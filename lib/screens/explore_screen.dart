import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/app_events.dart';
import '../controllers/explore_controller.dart';
import '../data/category_repository.dart';
import '../data/poi_repository.dart';
import '../models/nearby_poi.dart';
import '../services/location_service.dart';
import '../widgets/category_style.dart';
import '../widgets/poi_list_tile.dart';
import 'poi_details_screen.dart';

/// Builds the map part of Explore. The app gives the Google map (PoiMap);
/// widget tests give a simple box, because the Google map needs a real phone.
/// [onOpenPoi] opens a place's page (from a marker's info window).
typedef ExploreMapBuilder = Widget Function(
  ExploreController explore,
  double bottomFraction,
  ValueChanged<NearbyPoi> onOpenPoi,
);

/// Explore tab: places around the user, filtered by category and radius.
///
/// The map fills the screen, and the list of places sits in a sheet over it
/// that the user can drag up and down.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ExploreController(
        categories: context.read<CategoryRepository>(),
        pois: context.read<PoiRepository>(),
        location: context.read<LocationService>(),
        events: context.read<AppEvents>(),
      )..start(),
      child: const _ExploreView(),
    );
  }
}

class _ExploreView extends StatefulWidget {
  const _ExploreView();

  @override
  State<_ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<_ExploreView> {
  /// How much of the screen the list sheet covers at first.
  static const _sheetSize = 0.4;

  final _sheet = DraggableScrollableController();
  late final AppLifecycleListener _lifecycle;
  final _searchText = TextEditingController();
  bool _searching = false;
  Timer? _searchDelay;

  @override
  void initState() {
    super.initState();
    // Coming back from the phone's settings: check the location again.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) context.read<ExploreController>().onAppResumed();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _sheet.dispose();
    _searchDelay?.cancel();
    _searchText.dispose();
    super.dispose();
  }

  /// Searches a moment after the user stops typing, not on every letter.
  void _onSearchChanged(String text) {
    _searchDelay?.cancel();
    _searchDelay = Timer(
      const Duration(milliseconds: 400),
      () => _runSearch(text),
    );
  }

  void _runSearch(String text) {
    _searchDelay?.cancel();
    if (mounted) context.read<ExploreController>().setSearch(text);
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _searchText.clear();
      _runSearch('');
    }
  }

  void _openDetails(NearbyPoi poi) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PoiDetailsScreen(poiId: poi.id, preview: poi),
      ),
    );
  }

  /// Shows [poi] on the map and lowers the sheet so the map can be seen.
  void _showOnMap(NearbyPoi poi) {
    context.read<ExploreController>().selectPoi(poi);
    if (_sheet.isAttached && _sheet.size > _sheetSize) {
      _sheet.animateTo(
        _sheetSize,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final explore = context.watch<ExploreController>();
    final buildMap = context.read<ExploreMapBuilder>();
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchText,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search places by name',
                  border: InputBorder.none,
                ),
                onChanged: _onSearchChanged,
                onSubmitted: _runSearch,
              )
            : const Text('Snapmap'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: Column(
        children: [
          _CategoryBar(explore: explore),
          if (explore.locationProblem case final problem?)
            _LocationBanner(problem: problem, onFix: explore.useMyLocation),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: buildMap(explore, _sheetSize, _openDetails),
                ),
                DraggableScrollableSheet(
                  controller: _sheet,
                  initialChildSize: _sheetSize,
                  minChildSize: 0.15,
                  snap: true,
                  snapSizes: const [_sheetSize],
                  builder: (context, scrollController) => _NearbySheet(
                    explore: explore,
                    scrollController: scrollController,
                    onPoiTap: _openDetails,
                    onShowOnMap: _showOnMap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The category filter chips (Nature, Urban, ...).
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.explore});

  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    if (explore.categoriesFailed) {
      return _InlineError(
        message: 'Could not load categories.',
        onRetry: explore.retry,
      );
    }
    final categories = explore.categories;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          return FilterChip(
            avatar: Icon(
              categoryIcon(category.name),
              color: categoryColor(category.markerHue),
            ),
            label: Text(category.name),
            selected: explore.isCategorySelected(category.id),
            onSelected: (_) => explore.toggleCategory(category.id),
          );
        },
      ),
    );
  }
}

/// Shown when we can't use the phone's location.
class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.problem, required this.onFix});

  final LocationProblem problem;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final (message, action) = switch (problem) {
      LocationProblem.denied => ('Location permission is off.', 'Allow'),
      LocationProblem.deniedForever => (
        'Location permission is blocked for Snapmap.',
        'Settings',
      ),
      LocationProblem.serviceDisabled => (
        'Location is turned off on your phone.',
        'Turn on',
      ),
      LocationProblem.unavailable => (
        'Could not find your location.',
        'Try again',
      ),
    };
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Icon(
              Icons.location_off_outlined,
              color: colors.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$message Showing places around Amman.',
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
            TextButton(onPressed: onFix, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

/// The draggable sheet with the list of places.
class _NearbySheet extends StatelessWidget {
  const _NearbySheet({
    required this.explore,
    required this.scrollController,
    required this.onPoiTap,
    required this.onShowOnMap,
  });

  final ExploreController explore;
  final ScrollController scrollController;
  final ValueChanged<NearbyPoi> onPoiTap;
  final ValueChanged<NearbyPoi> onShowOnMap;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: CustomScrollView(
        // Using the sheet's controller lets a drag on the list move the sheet.
        controller: scrollController,
        slivers: [
          SliverToBoxAdapter(child: _SheetHeader(explore: explore)),
          ..._content(),
        ],
      ),
    );
  }

  List<Widget> _content() {
    final pois = explore.pois;
    if (pois.isEmpty) {
      final biggest = ExploreController.radiusOptionsKm.last;
      final Widget message;
      if (explore.isLocating) {
        message = const _SheetMessage.loading('Finding your location…');
      } else if (explore.isLoading) {
        message = const _SheetMessage.loading('Looking for places…');
      } else if (explore.failed) {
        message = _SheetMessage(
          icon: Icons.wifi_off,
          text: 'Could not load places. Check your internet connection.',
          actionLabel: 'Retry',
          onAction: explore.retry,
        );
      } else {
        message = _SheetMessage(
          icon: Icons.travel_explore,
          text: explore.search.isEmpty
              ? 'No places found within ${explore.radiusKm} km.'
              : 'No places called "${explore.search}" within '
                    '${explore.radiusKm} km.',
          actionLabel: explore.radiusKm < biggest
              ? 'Search within $biggest km'
              : null,
          onAction: () => explore.setRadiusKm(biggest),
        );
      }
      return [SliverToBoxAdapter(child: message)];
    }
    return [
      if (explore.failed)
        SliverToBoxAdapter(
          child: _InlineError(
            message: 'Could not update the list.',
            onRetry: explore.retry,
          ),
        ),
      SliverList.builder(
        itemCount: pois.length,
        itemBuilder: (context, index) {
          final poi = pois[index];
          return PoiListTile(
            poi: poi,
            selected: poi.id == explore.selectedPoiId,
            onTap: () => onPoiTap(poi),
            onShowOnMap: () => onShowOnMap(poi),
          );
        },
      ),
      if (explore.hasMore)
        SliverToBoxAdapter(child: _ShowMoreButton(explore: explore)),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}

/// Drag handle, the number of places, and the radius and sort menus.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.explore});

  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: theme.colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _title(),
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<int>(
                tooltip: 'Search radius',
                initialValue: explore.radiusKm,
                onSelected: explore.setRadiusKm,
                itemBuilder: (context) => [
                  for (final km in ExploreController.radiusOptionsKm)
                    PopupMenuItem(value: km, child: Text('$km km')),
                ],
                child: _MenuLabel(
                  icon: Icons.straighten,
                  text: '${explore.radiusKm} km',
                ),
              ),
              PopupMenuButton<PoiSort>(
                tooltip: 'Sort',
                initialValue: explore.sort,
                onSelected: explore.setSort,
                itemBuilder: (context) => [
                  for (final sort in PoiSort.values)
                    PopupMenuItem(value: sort, child: Text(sort.label)),
                ],
                child: _MenuLabel(icon: Icons.sort, text: explore.sort.label),
              ),
            ],
          ),
        ),
        if (explore.isLoading && explore.pois.isNotEmpty)
          const LinearProgressIndicator()
        else
          const SizedBox(height: 4),
      ],
    );
  }

  String _title() {
    final count = explore.pois.length;
    if (count == 0) return 'Places nearby';
    if (explore.hasMore) return '$count+ places';
    return count == 1 ? '1 place' : '$count places';
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 4),
          Text(text),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    );
  }
}

/// A short message in the sheet: a spinner or an icon, a text, and maybe a
/// button. It is one row, so it can be seen even when the sheet is low.
class _SheetMessage extends StatelessWidget {
  const _SheetMessage({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  const _SheetMessage.loading(this.text)
    : icon = null,
      actionLabel = null,
      onAction = null;

  /// The icon, or null to show a spinner.
  final IconData? icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 24,
                child: icon == null
                    ? const CircularProgressIndicator(strokeWidth: 2)
                    : Icon(icon),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(text)),
            ],
          ),
          // The button goes under the text, so a long label or a big font
          // size never squeezes the message.
          if (label != null)
            TextButton(onPressed: onAction, child: Text(label)),
        ],
      ),
    );
  }
}

/// "Show more" at the end of the list, to load the next 20 places.
class _ShowMoreButton extends StatelessWidget {
  const _ShowMoreButton({required this.explore});

  final ExploreController explore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Center(
        child: explore.isLoadingMore
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : TextButton(
                onPressed: explore.loadMore,
                child: Text(
                  explore.loadMoreFailed
                      ? 'Could not load more. Try again'
                      : 'Show more',
                ),
              ),
      ),
    );
  }
}

/// A one-line error with a Retry button.
class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(
        children: [
          const Icon(Icons.wifi_off),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
