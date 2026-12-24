import 'package:flutter/foundation.dart';

import '../models/properties_filter.dart';

class PropertiesHomeViewModel() extends ChangeNotifier {
  PropertiesFilter _filter = const PropertiesFilter();

  PropertiesFilter get filter => _filter;

  void update(PropertiesFilter next) {
    _filter = next;
    notifyListeners();
  }

  void reset() => update(PropertiesFilter(query: _filter.query));
}
