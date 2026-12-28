import '../../documents/models/library_document.dart';
import 'tenant_form_values.dart';
import 'tenant_party.dart';
import 'tenant_rent.dart';
import 'tenant_summary.dart';

/// Ce que charge le formulaire : rien pour une création ; pour une
/// modification, la fiche, l'accès à l'espace locataire et la dernière pièce
/// d'identité déposée (null si la bibliothèque est inaccessible à ce rôle).
class const TenantFormData({
  final TenantProfile? profile,
  final TenantAccess? access,
  final TenantState? state,
  final LibraryDocument? identity,
  final TenantFormValues? prefill,
}) {}
