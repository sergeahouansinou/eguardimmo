import 'package:flutter/widgets.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Pictogramme d'un appareil : tablette quand son nom l'indique, téléphone
/// sinon (l'API ne donne que le nom).
IconData deviceIcon(String name) {
  final lower = name.toLowerCase();
  return lower.contains('ipad') || lower.contains('tab')
      ? PlancheIcons.deviceLaptop
      : PlancheIcons.devicePhonePortrait;
}
