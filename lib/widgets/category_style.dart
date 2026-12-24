import 'package:material_ui/material_ui.dart';

/// The colour of a category, from its marker hue (0-359). The map markers
/// will use the same hue, so a category looks the same everywhere.
Color categoryColor(double hue) =>
    HSVColor.fromAHSV(1, hue % 360, 0.75, 0.8).toColor();

/// The icon of a category.
IconData categoryIcon(String categoryName) {
  return switch (categoryName.toLowerCase()) {
    'nature' => Icons.park_outlined,
    'urban' => Icons.location_city_outlined,
    'architecture' => Icons.account_balance_outlined,
    'food' => Icons.restaurant_outlined,
    'sunset' => Icons.wb_twilight,
    _ => Icons.place_outlined,
  };
}
