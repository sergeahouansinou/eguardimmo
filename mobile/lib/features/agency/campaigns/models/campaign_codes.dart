abstract final class CampaignCodes() {
  static const roleForbidden = 'role_forbidden';
  static const featureNotInPlan = 'feature_not_in_plan';
  static const twoFactorRequired = 'two_factor_required';
  static const versionConflict = 'campaign_version_conflict';
  static const notEditable = 'campaign_not_editable';

  static const roleForbiddenMessage =
      'Les diffusions sont réservées aux propriétaires, administrateurs et gestionnaires de l’agence. Votre rôle ne permet pas de les consulter.';
  static const featureNotInPlanMessage =
      'Votre formule actuelle n’inclut pas les diffusions. Une formule supérieure permet d’envoyer des e-mails groupés à vos locataires et à vos mandants.';
  static const twoFactorRequiredMessage =
      'Envoyer ou programmer une diffusion exige la double authentification. Activez-la dans la sécurité de votre compte, puis revenez ici.';
  static const versionConflictMessage =
      'Cette diffusion a été modifiée entre-temps. La version à jour est rechargée : vérifiez-la puis enregistrez de nouveau.';
}
