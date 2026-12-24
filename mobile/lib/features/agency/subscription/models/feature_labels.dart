import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import 'billing_catalog.dart';

abstract final class FeatureLabels() {
  static const _labels = {
    'properties': 'Biens',
    'tenants': 'Locataires',
    'leases': 'Baux',
    'inspections': 'États des lieux',
    'storage_mb': 'Stockage',
    'users': 'Utilisateurs',
    'signatures_monthly': 'Signatures par mois',
    'rent': 'Loyers',
    'documents': 'Documents',
    'mandates': 'Mandats',
    'owner_funds': 'Fonds des propriétaires',
    'charges': 'Charges',
    'banking': 'Banque',
    'invoicing': 'Facturation',
    'maintenance': 'Maintenance',
    'recovery': 'Recouvrement',
    'messaging': 'Messagerie',
    'campaigns': 'Diffusions',
    'reporting': 'Rapports',
  };

  static String of(String feature) => _labels[feature] ?? feature;

  static String number(int value) =>
      NumberFormat.decimalPattern(Formatters.locale).format(value);

  static String quantity(String feature, int value) =>
      feature == 'storage_mb' ? _storage(value) : number(value);

  static String _storage(int megabytes) {
    if (megabytes < 1024) return Formatters.fileSize(megabytes * 1024 * 1024);
    final gigabytes = NumberFormat(
      '0.#',
      Formatters.locale,
    ).format(megabytes / 1024);
    return '$gigabytes Go';
  }

  static String entitlement(PlanEntitlement entitlement) {
    if (!entitlement.enabled || entitlement.limit == 0) return 'Non inclus';
    final limit = entitlement.limit;
    return limit == null ? 'Illimité' : quantity(entitlement.feature, limit);
  }
}
