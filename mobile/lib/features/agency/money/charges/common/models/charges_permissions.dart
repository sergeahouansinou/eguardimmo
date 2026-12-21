import '../../../models/money_access.dart';

/// Droits de l'écran, lus dans la matrice des rôles. Indication d'affichage :
/// le serveur applique les droits.
class const ChargesPermissions({
  final bool write = false,
  final bool thirdParty = false,
  final bool issue = false,
}) {
  factory ChargesPermissions.of(MoneyAccess? access) => access == null
      ? const ChargesPermissions()
      : ChargesPermissions(
          write: access.canWrite(MoneyDomain.charges),
          thirdParty: access.canWrite(MoneyDomain.chargesThirdParty),
          issue: access.canWrite(MoneyDomain.chargesIssue),
        );

  bool get approve => thirdParty;
  bool get export => thirdParty;
}
