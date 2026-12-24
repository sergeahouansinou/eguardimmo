import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../shared/planche/planche.dart';

typedef TradeLook = ({IconData icon, PlancheTone tone});

/// Icône et teinte d'un métier (plomberie, électricité, chauffage…) ; un
/// métier inconnu reçoit la clé à molette.
TradeLook tradeLook(String? label) {
  final key = ListDisplaySpec.fold(label ?? '');
  if (key.contains('plomb') || key.contains('humid')) {
    return (icon: PlancheIcons.drop, tone: PlancheTone.info);
  }
  if (key.contains('electr')) {
    return (icon: PlancheIcons.bolt, tone: PlancheTone.warning);
  }
  if (key.contains('chauff')) {
    return (icon: PlancheIcons.flame, tone: PlancheTone.danger);
  }
  if (key.contains('serrur')) {
    return (icon: PlancheIcons.lock, tone: PlancheTone.neutral);
  }
  if (key.contains('nuisib')) {
    return (icon: PlancheIcons.bug, tone: PlancheTone.warning);
  }
  if (key.contains('autre')) {
    return (icon: PlancheIcons.more, tone: PlancheTone.neutral);
  }
  return (icon: PlancheIcons.wrench, tone: PlancheTone.info);
}

/// Pastille de 36 px d'un fournisseur : l'icône de son premier métier.
class const SupplierTile({
  super.key,
  required final String? trade,
  final double size = 36,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final look = tradeLook(trade);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: look.tone.tint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(look.icon, size: size * .55, color: look.tone.iconColor),
      ),
    );
  }
}
