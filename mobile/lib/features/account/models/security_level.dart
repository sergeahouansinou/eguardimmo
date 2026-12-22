import 'security_overview.dart';

class const SecurityMeasure({
  required final String label,
  required final bool ok,
}) {}

/// Niveau de protection de la maquette 43 : quatre mesures, une barre à 25 %
/// par mesure active. « Appareils connectés reconnus » vaut vrai tant
/// qu'aucune tentative de connexion n'a échoué récemment.
class const SecurityLevel({required final List<SecurityMeasure> measures}) {
  factory SecurityLevel.of(
    SecurityOverview overview,
    SignInActivity activity,
  ) => SecurityLevel(
    measures: [
      SecurityMeasure(
        label: 'Adresse e-mail vérifiée',
        ok: overview.emailVerified,
      ),
      SecurityMeasure(label: 'Mot de passe défini', ok: overview.hasPassword),
      SecurityMeasure(
        label: overview.twoFactor.enabled
            ? 'Double authentification activée'
            : 'Double authentification désactivée',
        ok: overview.twoFactor.enabled,
      ),
      SecurityMeasure(
        label: 'Appareils connectés reconnus',
        ok: activity.failedAttempts == 0,
      ),
    ],
  );

  int get score => measures.where((measure) => measure.ok).length;

  double get fraction => score / measures.length;

  bool get protectedAccount => score == measures.length;

  String get title =>
      protectedAccount ? 'Compte bien protégé' : 'Protection à renforcer';
}
