import 'package:flutter/foundation.dart';

import '../models/place_models.dart';

class PlacesHomeViewModel() extends ChangeNotifier {
  PlacesFilter _filter = const PlacesFilter();

  PlacesFilter get filter => _filter;

  void update(PlacesFilter next) {
    _filter = next;
    notifyListeners();
  }

  void reset() => update(PlacesFilter(query: _filter.query));
}
