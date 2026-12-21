import 'package:url_launcher/url_launcher.dart';

import 'app_logger.dart';

/// Appel ou SMS vers un numéro lu dans les données de l'agence. Le numéro est
/// réduit à ses chiffres et au « + » initial avant de composer l'URL : aucun
/// autre schéma que `tel` et `sms` n'est jamais ouvert.
class const PhoneLauncher({final AppLogger logger = const AppLogger()}) {
  static final RegExp _accepted = RegExp(r'^\+?[0-9]{6,20}$');

  static String? normalize(String raw) {
    final trimmed = raw.trim();
    final plus = trimmed.startsWith('+') ? '+' : '';
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    final number = '$plus$digits';
    return _accepted.hasMatch(number) ? number : null;
  }

  Future<bool> call(String phone) => _open('tel', phone);

  Future<bool> message(String phone) => _open('sms', phone);

  Future<bool> _open(String scheme, String phone) async {
    final number = normalize(phone);
    if (number == null) {
      logger.warning('Numéro refusé');
      return false;
    }
    try {
      return await launchUrl(
        Uri(scheme: scheme, path: number),
        mode: LaunchMode.externalApplication,
      );
    } on Exception catch (error, stack) {
      logger.error('Ouverture impossible', error: error, stack: stack);
      return false;
    }
  }
}
