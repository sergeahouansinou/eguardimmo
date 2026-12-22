import 'tenant_form_values.dart';

/// Contrôles du formulaire locataire, avec les messages de la maquette. Le
/// serveur revalide tout et reste l'autorité.
abstract final class TenantFormRules() {
  static const nameRequired = 'Le nom est obligatoire.';
  static const companyRequired = 'La raison sociale est obligatoire.';
  static const sirenInvalid = 'Le SIREN comporte 9 chiffres.';
  static const contactRequired =
      'Renseignez au moins un e-mail ou un téléphone.';
  static const emailInvalid = 'Adresse e-mail invalide.';
  static const phoneInvalid = 'Numéro invalide : chiffres uniquement.';
  static const birthInvalid = 'Date invalide (jj/mm/aaaa, passée).';
  static const addressIncomplete =
      'Adresse incomplète : rue, code postal et ville.';
  static const inviteNeedsEmail =
      'Un e-mail est nécessaire pour envoyer l’invitation.';
  static const duplicateUnchecked =
      'Cochez « Créer quand même » ou modifiez la fiche.';

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^\+?[\d\s.]{6,20}$');

  static Map<TenantField, String> validate(
    TenantFormValues values, {
    required DateTime today,
    bool invite = false,
    bool duplicateShown = false,
    bool duplicateAccepted = false,
    bool creation = true,
  }) {
    final errors = <TenantField, String>{};
    if (values.isCompany) {
      if (values.companyName.trim().isEmpty) {
        errors[TenantField.name] = companyRequired;
      }
      final siren = values.sirenDigits;
      if (siren.isNotEmpty && !RegExp(r'^\d{9}$').hasMatch(siren)) {
        errors[TenantField.siren] = sirenInvalid;
      }
    } else {
      if (values.lastName.trim().isEmpty) {
        errors[TenantField.name] = nameRequired;
      }
      final birth = values.birth.trim();
      if (birth.isNotEmpty && !_validBirth(birth, today)) {
        errors[TenantField.birth] = birthInvalid;
      }
    }
    final email = values.email.trim();
    final phone = values.phone.trim();
    if (email.isEmpty && phone.isEmpty) {
      errors[TenantField.contact] = contactRequired;
    }
    if (email.isNotEmpty && !_email.hasMatch(email)) {
      errors[TenantField.email] = emailInvalid;
    }
    if (phone.isNotEmpty && !_phone.hasMatch(phone)) {
      errors[TenantField.phone] = phoneInvalid;
    }
    if (_partialAddress(values)) {
      errors[TenantField.address] = addressIncomplete;
    }
    if (creation && invite && email.isEmpty) {
      errors[TenantField.invite] = inviteNeedsEmail;
    }
    if (creation && duplicateShown && !duplicateAccepted) {
      errors[TenantField.duplicate] = duplicateUnchecked;
    }
    return errors;
  }

  static bool _partialAddress(TenantFormValues values) {
    final filled = [
      values.line1,
      values.postalCode,
      values.city,
    ].where((part) => part.trim().isNotEmpty).length;
    return filled > 0 && filled < 3;
  }

  static bool _validBirth(String text, DateTime today) {
    final date = TenantFormValues.parseBirth(text);
    if (date == null || date.year < 1900) return false;
    return !date.isAfter(DateTime(today.year, today.month, today.day));
  }

  static int requiredRemaining(TenantFormValues values) {
    var missing = 0;
    final named = values.isCompany
        ? values.companyName.trim().isNotEmpty
        : values.lastName.trim().isNotEmpty;
    if (!named) missing++;
    if (values.email.trim().isEmpty) missing++;
    return missing;
  }
}
