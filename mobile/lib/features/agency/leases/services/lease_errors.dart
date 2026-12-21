import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/api_error_text.dart';

abstract final class LeaseErrors() {
  static const staleVersion =
      'Ce bail a été modifié entre-temps : il vient d’être rechargé. '
      'Vérifiez-le puis recommencez.';

  static const uncertainHint =
      'La connexion a été interrompue : consultez la liste des baux pour '
      'vérifier si l’opération a abouti avant de réessayer.';

  static const _messages = {
    'lease_stale_version': staleVersion,
    'lease_not_draft':
        'Cette opération n’est possible que sur un bail en brouillon.',
    'lease_not_signed': 'Cette opération n’est possible que sur un bail signé.',
    'lease_archived': 'Ce bail est archivé : restaurez-le pour le modifier.',
    'lease_already_terminated': 'Ce bail est déjà terminé ou annulé.',
    'lease_overlap':
        'Un autre bail signé occupe déjà ce lot sur cette période.',
    'lease_unit_conflict':
        'Ce lot est déjà rattaché au bail sur cette période.',
    'lease_main_unit_conflict': 'Le bail a déjà un lot principal.',
    'lease_party_conflict':
        'Ce contact a déjà ce rôle dans le bail sur cette période.',
    'lease_term_overlap':
        'Une révision existe déjà à cette date pour cette composante.',
    'lease_last_tenant':
        'Impossible de retirer le dernier locataire : résiliez le bail.',
    'lease_notice_exists': 'Un préavis est déjà enregistré : cochez « Remplacer le préavis existant ».',
    'lease_renewal_not_allowed': 'Ce bail ne peut pas être renouvelé (pas de terme, préavis en cours ou terme non atteint).',
    'lease_not_archivable':
        'Un bail en cours ou résilié avant sa fin ne peut pas être archivé.',
    'lease_revision_not_allowed': 'Ce régime n’autorise pas la révision du loyer par indice. Utilisez un avenant.',
    'lease_revision_too_early': 'Une révision n’est possible qu’un an après le début du bail ou la dernière révision.',
    'lease_term_not_indexed': 'Cette composante n’est pas indexée : elle ne peut pas être révisée par indice.',
    'lease_deposit_locked':
        'Le dépôt de garantie ne peut plus être modifié après la signature.',
    'lease_notice_not_allowed': 'Un préavis ne peut pas être enregistré ici.',
    'lease_period_invalid':
        'Les dates indiquées sont en dehors de la période du bail.',
    'lease_no_main_unit': 'Le bail doit garder un lot principal ouvert.',
    'lease_no_tenant': 'Le bail doit avoir au moins un locataire.',
    'lease_no_rent':
        'Le bail doit avoir une ligne de loyer en vigueur à sa date de début.',
    'lease_signature_invalid':
        'La date de signature ou le fichier signé est invalide.',
    'lease_notice_invalid':
        'Les dates du préavis ne respectent pas le délai légal. '
        'Pour une fin anticipée, choisissez la résiliation amiable.',
    'lease_component_invalid': 'Une composante de loyer est invalide.',
    'lease_deposit_over_cap':
        'Le dépôt de garantie dépasse le plafond autorisé pour ce régime.',
    'lease_unit_not_available':
        'Un lot choisi n’est pas disponible (archivé ou d’un autre pays).',
    'lease_party_not_available':
        'Un contact choisi n’est pas disponible (anonymisé).',
    'lease_party_not_found':
        'Le locataire garanti doit faire partie des locataires du bail.',
    'lease_unit_not_found': 'Ce lot n’appartient pas au bail.',
    'lease_document_invalid': 'Cette pièce n’a pas été envoyée pour ce bail ou son destinataire est invalide.',
    'lease_document_not_found': 'Cette pièce n’existe plus.',
    'lease_not_found': 'Ce bail est introuvable.',
    'jurisdiction_unsupported': jurisdictionUnsupported,
    'lease_jurisdiction_unsupported': jurisdictionUnsupported,
    'notice_request_exists': 'Une demande de congé est déjà en cours.',
    'notice_request_locked':
        'Cette demande de congé est déjà accusée, close ou retirée.',
    'notice_request_not_found': 'Cette demande de congé est introuvable.',
    'insurance_submission_not_pending': 'Cette attestation a déjà été traitée.',
    'insurance_submission_not_allowed':
        'Une attestation ne peut pas être demandée pour ce bail.',
    'insurance_period_invalid':
        'L’attestation est échue : refusez-la avec le motif « échue ».',
    'insurance_reminder_too_soon':
        'Une relance a déjà été envoyée il y a moins de 7 jours.',
    'role_forbidden': 'Votre rôle ne permet pas cette action.',
    'organization_suspended':
        'L’organisation est suspendue : les modifications sont bloquées.',
    'two_factor_required': 'L’authentification à deux facteurs est requise pour cette organisation.',
    'attachment_not_ready':
        'Le fichier est en cours d’analyse, réessayez dans un instant.',
    'attachment_infected': 'Ce fichier a été refusé par l’analyse de sécurité.',
  };

  static const jurisdictionUnsupported =
      'Aucun régime de bail n’est disponible pour le pays de ce lot.';

  static String text(ApiException error) {
    if (error.isValidation && error.code == 'validation_failed') {
      return ApiErrorText.of(error);
    }
    if (error.code == 'plan_quota_reached' ||
        error.code == 'feature_not_in_plan') {
      return error.message;
    }
    if (error.isRateLimited && error.code == 'insurance_reminder_too_soon') {
      return _messages['insurance_reminder_too_soon']!;
    }
    return _messages[error.code] ?? ApiErrorText.of(error);
  }

  static bool isUncertain(ApiException error) {
    final status = error.statusCode;
    return status == null || status == 408 || status >= 500;
  }
}
