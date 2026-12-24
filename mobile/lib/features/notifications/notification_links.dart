import '../../core/routes/app_location.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/deep_link_guard.dart';

/// Les liens des notifications sont des chemins de l'application web
/// (`/interventions/{id}`, `/messages/{id}`…). Seuls les chemins connus sont
/// convertis, puis validés par [DeepLinkGuard] ; le reste n'ouvre aucun écran.
abstract final class NotificationLinks() {
  static AppLocation? resolve(String? href) {
    if (href == null || !href.startsWith('/') || href.startsWith('//')) {
      return null;
    }
    final uri = Uri.tryParse(href);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
    final List<String> segments;
    try {
      segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    } on FormatException {
      return null;
    }
    final mobile = switch (segments) {
      ['messages', final id] => '/messages/conversations/$id',
      ['support', final id] => '/messages/support/$id',
      ['interventions', final id] => '/profil/agence/interventions/$id',
      ['demandes', final id] => '/profil/locataire/demandes/$id',
      ['finances', 'impayes'] => '/profil/agence/impayes',
      ['messages'] => RouteName.messages,
      ['support'] => RouteName.support,
      ['finances', 'recouvrement'] => RouteName.agencyRecoveryHome,
      ['finances', 'encaissements'] => RouteName.agencyMoneyHome,
      ['conformite'] || ['conformite', _] => RouteName.agencyDocumentsHome,
      ['taches'] || ['taches', _] => RouteName.agencyTasks,
      ['agenda'] => RouteName.agencyPlanningHome,
      ['compte', 'donnees-personnelles'] ||
      ['compte', 'donnees-personnelles', _] => RouteName.accountPrivacy,
      ['transfert-propriete'] => RouteName.ownershipTransfer,
      ['transfert-propriete', final id] => '${RouteName.ownershipTransfer}/$id',
      ['signature-bail'] => RouteName.leaseSignature,
      ['signature-bail', final id] => '${RouteName.leaseSignature}/$id',
      ['invitations'] => RouteName.invitations,
      ['compte', 'demande-professionnelle'] => RouteName.proRequest,
      ['notifications'] => '/notifications',
      _ => null,
    };
    if (mobile == null) return null;
    return DeepLinkGuard.resolve(Uri(path: mobile));
  }
}
