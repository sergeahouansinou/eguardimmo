enum ConsentKind() {
  marketing,
  audience,
  personalized,
}

/// Les trois consentements de la maquette 47. `marketing` est null quand le
/// serveur ne propose pas le réglage (la ligne reste affichée, inactive).
class const Consents({
  required final bool? marketing,
  required final bool audience,
  required final bool personalized,
}) {
  bool? valueOf(ConsentKind kind) => switch (kind) {
    ConsentKind.marketing => marketing,
    ConsentKind.audience => audience,
    ConsentKind.personalized => personalized,
  };

  Consents withValue(ConsentKind kind, bool value) => Consents(
    marketing: kind == ConsentKind.marketing ? value : marketing,
    audience: kind == ConsentKind.audience ? value : audience,
    personalized: kind == ConsentKind.personalized ? value : personalized,
  );
}
