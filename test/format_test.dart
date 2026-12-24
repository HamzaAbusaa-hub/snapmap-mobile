import 'package:flutter_test/flutter_test.dart';
import 'package:snapmap/utils/format.dart';

void main() {
  test('formatDistance uses metres under 1 km and kilometres above', () {
    expect(formatDistance(227.4), '227 m');
    expect(formatDistance(999.6), '1.0 km');
    expect(formatDistance(1456), '1.5 km');
    expect(formatDistance(12400), '12 km');
  });

  test('formatPhotoCount', () {
    expect(formatPhotoCount(0), 'No photos yet');
    expect(formatPhotoCount(1), '1 photo');
    expect(formatPhotoCount(7), '7 photos');
  });
}
