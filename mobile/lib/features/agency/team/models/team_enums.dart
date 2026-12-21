enum MemberRole(final String wire, final String label, final String summary) {
  owner('owner', 'Titulaire', 'Tous les droits sur l’agence.'),
  admin(
    'admin',
    'Administrateur',
    'Gère l’équipe, l’abonnement et les paramètres.',
  ),
  manager(
    'manager',
    'Gestionnaire',
    'Gère le portefeuille, les loyers et les interventions.',
  ),
  accountant(
    'accountant',
    'Comptable',
    'Suit la comptabilité, les loyers et les rapports.',
  );

  static const invitable = [admin, manager, accountant];

  static MemberRole? tryParse(String wire) {
    for (final role in values) {
      if (role.wire == wire) return role;
    }
    return null;
  }

  static MemberRole parse(String wire) =>
      tryParse(wire) ?? (throw FormatException('Rôle inconnu : « $wire »'));

  static String labelOf(String wire) => tryParse(wire)?.label ?? wire;
}

enum MemberStatus(final String wire, final String label) {
  invited('invited', 'Invité'),
  active('active', 'Actif'),
  disabled('disabled', 'Désactivé');

  static MemberStatus parse(String wire) {
    for (final status in values) {
      if (status.wire == wire) return status;
    }
    throw FormatException('Statut inconnu : « $wire »');
  }
}

enum TwoFactorState(final String wire, final String label) {
  enabled('enabled', 'activée'),
  disabled('disabled', 'désactivée'),
  pending('pending', 'en attente');

  static TwoFactorState parse(String wire) {
    for (final state in values) {
      if (state.wire == wire) return state;
    }
    throw FormatException(
      'État de double authentification inconnu : « $wire »',
    );
  }
}

enum Civility(final String wire, final String label) {
  mr('mr', 'M.'),
  mrs('mrs', 'Mme');

  static Civility? parse(String? wire) {
    if (wire == null) return null;
    for (final civility in values) {
      if (civility.wire == wire) return civility;
    }
    throw FormatException('Civilité inconnue : « $wire »');
  }
}
