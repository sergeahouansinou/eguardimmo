import '../../models/money_access.dart';

/// Droits d'affichage du rôle courant sur les fonds de tiers. Le serveur
/// applique les droits ; ceci masque seulement les actions inutilisables.
class const OwnerFundsAccess({
  required final bool canRead,
  required final bool canPrepare,
  required final bool canSensitive,
}) {
  factory OwnerFundsAccess.from(MoneyAccess access) => OwnerFundsAccess(
    canRead: access.canRead(MoneyDomain.ownerFunds),
    canPrepare:
        access.level(MoneyDomain.ownerFunds) == MoneyLevel.prepare ||
        access.canWrite(MoneyDomain.ownerFunds),
    canSensitive: access.canWrite(MoneyDomain.ownerFundsSensitive),
  );

  static const readOnly = OwnerFundsAccess(
    canRead: true,
    canPrepare: false,
    canSensitive: false,
  );
}
