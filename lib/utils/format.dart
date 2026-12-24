/// Formats a distance for the list: "850 m", "1.4 km", "12 km".
String formatDistance(double meters) {
  final rounded = meters.round();
  if (rounded < 1000) return '$rounded m';
  final km = meters / 1000;
  return km < 10 ? '${km.toStringAsFixed(1)} km' : '${km.round()} km';
}

/// "No photos yet", "1 photo", "5 photos".
String formatPhotoCount(int count) => switch (count) {
  0 => 'No photos yet',
  1 => '1 photo',
  _ => '$count photos',
};
