import 'package:material_ui/material_ui.dart';

import '../models/nearby_poi.dart';
import '../utils/format.dart';
import 'category_style.dart';

/// One place in the nearby list: category icon, name, distance and photos.
class PoiListTile extends StatelessWidget {
  const PoiListTile({required this.poi, this.onTap, super.key});

  final NearbyPoi poi;
  final VoidCallback? onTap;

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
      onTap: onTap,
    );
  }
}
