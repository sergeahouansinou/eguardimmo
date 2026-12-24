import 'package:flutter/foundation.dart';

enum AppEnvironment() {
  dev,
  staging,
  prod;

  static AppEnvironment? parse(String value) {
    for (final environment in values) {
      if (environment.name == value) return environment;
    }
    return null;
  }
}

/// Unique point d'entrée de la configuration : tout lien externe, adresse,
/// identifiant public ou réglage qui peut changer vit ici et dans env/*.json.
/// Les valeurs sont compilées dans le binaire : jamais de secret.
class const AppConfig({
  required final String environmentName,
  required final String apiBaseUrl,
  required final bool apiBaseUrlProvided,
  required final String termsUrl,
  required final String privacyUrl,
  required final String supportEmail,
  required final String appVersion,
  final String apiPinsRaw = '',
  final String paymentHostsRaw = '',
  final String googleClientId = '',
  final String googleServerClientId = '',
  final bool appleSignInEnabled = false,
  final String sebookUrl = 'https://example.com',
  final String mapTileUrl = defaultMapTileUrl,
  final String mapAttribution = defaultMapAttribution,
  final String contactPhone = '+33 1 80 00 00 00',
  final String contactEmail = 'contact@eguardimmo.com',
  final String websiteUrl = 'https://example.com',
  final String storeUrl = 'https://example.com/application',
}) {
  static const defaultMapTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const defaultMapAttribution = '© contributeurs OpenStreetMap';

  static const AppConfig current = AppConfig(
    environmentName: String.fromEnvironment('ENV', defaultValue: 'dev'),
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://localhost:8000/api/v1',
    ),
    apiBaseUrlProvided: bool.hasEnvironment('API_BASE_URL'),
    termsUrl: String.fromEnvironment(
      'TERMS_URL',
      defaultValue: 'https://example.com/conditions',
    ),
    privacyUrl: String.fromEnvironment(
      'PRIVACY_URL',
      defaultValue: 'https://example.com/confidentialite',
    ),
    supportEmail: String.fromEnvironment(
      'SUPPORT_EMAIL',
      defaultValue: 'support@example.com',
    ),
    appVersion: String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0'),
    apiPinsRaw: String.fromEnvironment('API_PINS'),
    paymentHostsRaw: String.fromEnvironment('PAYMENT_HOSTS'),
    googleClientId: String.fromEnvironment('GOOGLE_CLIENT_ID'),
    googleServerClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
    appleSignInEnabled: bool.fromEnvironment('APPLE_SIGN_IN'),
    sebookUrl: String.fromEnvironment(
      'SEBOOK_URL',
      defaultValue: 'https://example.com',
    ),
    mapTileUrl: String.fromEnvironment(
      'MAP_TILE_URL',
      defaultValue: defaultMapTileUrl,
    ),
    mapAttribution: String.fromEnvironment(
      'MAP_ATTRIBUTION',
      defaultValue: defaultMapAttribution,
    ),
    contactPhone: String.fromEnvironment(
      'CONTACT_PHONE',
      defaultValue: '+33 1 80 00 00 00',
    ),
    contactEmail: String.fromEnvironment(
      'CONTACT_EMAIL',
      defaultValue: 'contact@eguardimmo.com',
    ),
    websiteUrl: String.fromEnvironment(
      'WEBSITE_URL',
      defaultValue: 'https://example.com',
    ),
    storeUrl: String.fromEnvironment(
      'STORE_URL',
      defaultValue: 'https://example.com/application',
    ),
  );

  /// Empreintes SPKI SHA-256 (base64) acceptées pour l'API : courante puis
  /// secours. `dart-define-from-file` ne transporte que des textes : liste
  /// séparée par des virgules.
  static final RegExp pinPattern = RegExp(r'^[A-Za-z0-9+/]{43}=$');
  static const minimumPins = 2;

  AppEnvironment? get environment => AppEnvironment.parse(environmentName);
  bool get isProd => environment == AppEnvironment.prod;

  List<String> get apiPins => [
    for (final pin in apiPinsRaw.split(','))
      if (pin.trim().isNotEmpty) pin.trim(),
  ];

  /// Hôtes des pages de paiement des prestataires, séparés par des virgules.
  /// Vide : aucune page de paiement ne s'ouvre.
  Set<String> get paymentHosts => {
    for (final host in paymentHostsRaw.split(','))
      if (host.trim().isNotEmpty) host.trim().toLowerCase(),
  };

  static final RegExp hostPattern = RegExp(
    r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$',
  );

  /// Durci dès qu'on n'est pas en debug OU que `ENV` n'est pas `dev` : un
  /// build profile ou release ne se comporte jamais comme un poste de dev.
  bool isHardened({bool debugMode = kDebugMode}) =>
      !debugMode || environment != AppEnvironment.dev;

  bool requiresHttps({bool debugMode = kDebugMode}) =>
      isHardened(debugMode: debugMode);

  bool pinningEnabled({bool debugMode = kDebugMode}) =>
      isHardened(debugMode: debugMode);

  bool logsEnabled({bool debugMode = kDebugMode}) =>
      !isHardened(debugMode: debugMode);

  List<String> validate({bool debugMode = kDebugMode}) {
    final problems = <String>[];
    final environment = this.environment;
    if (environment == null) {
      problems.add(
        'ENV « $environmentName » inconnu (attendu : dev, staging ou prod).',
      );
    }
    if (environment != AppEnvironment.dev && !apiBaseUrlProvided) {
      problems.add('API_BASE_URL est obligatoire hors dev.');
    }
    final strict = requiresHttps(debugMode: debugMode);
    final urls = {
      'API_BASE_URL': apiBaseUrl,
      'TERMS_URL': termsUrl,
      'PRIVACY_URL': privacyUrl,
      'SEBOOK_URL': sebookUrl,
      'MAP_TILE_URL': mapTileUrl,
      'WEBSITE_URL': websiteUrl,
      'STORE_URL': storeUrl,
    };
    for (final MapEntry(:key, :value) in urls.entries) {
      final uri = Uri.tryParse(value);
      if (uri == null || !uri.isAbsolute || uri.host.isEmpty) {
        problems.add('$key n’est pas une URL absolue valide.');
      } else if (strict && uri.scheme != 'https') {
        problems.add('$key doit être en HTTPS (hors debug).');
      }
    }
    for (final host in paymentHosts) {
      if (!hostPattern.hasMatch(host)) {
        problems.add(
          'PAYMENT_HOSTS contient un hôte invalide : « $host » (nom d’hôte seul, sans schéma ni chemin).',
        );
      }
    }
    if (!_emailPattern.hasMatch(supportEmail)) {
      problems.add('SUPPORT_EMAIL n’est pas une adresse e-mail valide.');
    }
    if (!_emailPattern.hasMatch(contactEmail)) {
      problems.add('CONTACT_EMAIL n’est pas une adresse e-mail valide.');
    }
    if (!_contactPhonePattern.hasMatch(contactPhone)) {
      problems.add('CONTACT_PHONE n’est pas un numéro international valide.');
    }
    if (pinningEnabled(debugMode: debugMode)) {
      problems.addAll(_pinProblems());
    }
    return problems;
  }

  List<String> _pinProblems() {
    final pins = apiPins;
    final problems = <String>[];
    for (final pin in pins) {
      if (!pinPattern.hasMatch(pin)) {
        problems.add(
          'API_PINS contient une empreinte invalide : « $pin » (SHA-256 du SPKI en base64, 44 caractères).',
        );
      }
    }
    if (pins.toSet().length < minimumPins) {
      problems.add(
        'API_PINS : au moins $minimumPins empreintes distinctes (courante et secours) sont obligatoires hors dev.',
      );
    }
    return problems;
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _contactPhonePattern = RegExp(r'^\+[0-9 ]{6,24}$');

  /// Chiffres du numéro de contact, sans « + » ni espaces (lien WhatsApp).
  String get contactPhoneDigits => contactPhone.replaceAll(RegExp(r'\D'), '');
}
