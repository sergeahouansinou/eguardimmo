import 'package:flutter/widgets.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../org_ui/ag_overlays.dart';

/// Annonce le résultat d'une écriture par un toast : succès, refus du serveur
/// ou rien (double soumission, preuve d'identité refusée). Vrai si réussie.
bool announceWrite(BuildContext context, WriteResult result, String success) {
  switch (result) {
    case WriteDone():
      agToast(context, success);
      return true;
    case WriteRefused(:final message):
      agToast(context, message, warning: true);
      return false;
    case WriteIgnored():
      return false;
  }
}
