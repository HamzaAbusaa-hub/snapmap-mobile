import 'package:flutter/foundation.dart';

/// Tells open screens that places or photos changed (one was added), so the
/// map, the place pages and the profile load them again.
class AppEvents extends ChangeNotifier {
  void placesChanged() => notifyListeners();
}
