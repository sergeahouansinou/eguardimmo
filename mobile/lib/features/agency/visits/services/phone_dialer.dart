import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/app_logger.dart';

class const PhoneDialer({final AppLogger logger = const AppLogger()}) {
  static final RegExp _valid = RegExp(r'^\+?[0-9]{3,20}$');

  static String? normalize(String phone) {
    final compact = phone.replaceAll(RegExp(r'[\s().\-/]'), '');
    return _valid.hasMatch(compact) ? compact : null;
  }

  Future<bool> dial(String phone) async {
    final number = normalize(phone);
    if (number == null) return false;
    try {
      return await launchUrl(Uri(scheme: 'tel', path: number));
    } on Exception catch (error, stack) {
      logger.error('Appel impossible', error: error, stack: stack);
      return false;
    }
  }
}
