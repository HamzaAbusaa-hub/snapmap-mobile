import 'package:material_ui/material_ui.dart';

import '../models/nearby_poi.dart';
import '../utils/format.dart';
import 'category_style.dart';

/// One place in the nearby list: category icon, name, distance and photos.
class PoiListTile extends StatelessWidget {
  const PoiListTile({
    required this.poi,
    this.selected = false,
    this.onTap,
    this.onShowOnMap,
    super.key,
  });

  final NearbyPoi poi;

  /// True when this place is the one shown on the map.
  final bool selected;

  /// Opens the place's page.
  final VoidCallback? onTap;

  /// Moves the map to the place.
  final VoidCallback? onShowOnMap;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(poi.markerHue);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        foregroundColor: color,
        child: Icon(categoryIcon(poi.categoryName)),
      ),
      title: Text(poi.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${poi.categoryName} · ${formatDistance(poi.distanceMeters)}'
        ' · ${formatPhotoCount(poi.photoCount)}',
      ),
      trailing: onShowOnMap == null
          ? null
          : IconButton(
              tooltip: 'Show on map',
              icon: const Icon(Icons.map_outlined),
              onPressed: onShowOnMap,
            ),
      selected: selected,
      onTap: onTap,
    );
  }
}
