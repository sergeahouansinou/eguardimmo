import '../../../../core/utils/formatters.dart';
import '../../forms/number_input.dart';
import '../../visits/listings/models/listing_draft.dart';
import 'wizard_form.dart';

abstract final class WizardValidation() {
  static const photosKey = 'photos';

  static const stepOfKey = {
    'line1': WizardStep.details,
    'postal': WizardStep.details,
    'city': WizardStep.details,
    'title': WizardStep.details,
    'area': WizardStep.details,
    'price': WizardStep.price,
    'deposit': WizardStep.price,
    'minNights': WizardStep.price,
    'capacity': WizardStep.rooms,
    'floor': WizardStep.rooms,
    'description': WizardStep.extras,
    photosKey: WizardStep.gallery,
  };

  static Map<String, String> check(
    WizardStep step,
    WizardForm form, {
    required String currency,
  }) => switch (step) {
    WizardStep.details => _details(form),
    WizardStep.price => _price(form, currency),
    WizardStep.rooms => _rooms(form),
    WizardStep.extras => _extras(form),
    WizardStep.gallery => _gallery(form),
  };

  static WizardStep? firstInvalid(WizardForm form, {required String currency}) {
    for (final step in form.steps) {
      if (check(step, form, currency: currency).isNotEmpty) return step;
    }
    return null;
  }

  static Map<String, String> _details(WizardForm form) {
    final errors = <String, String>{};
    if (form.line1.trim().isEmpty) {
      errors['line1'] = 'Veuillez renseigner l’adresse de l’annonce.';
    } else if (form.line1.trim().length > 200) {
      errors['line1'] = '200 caractères au plus.';
    }
    final postal = form.postal.trim();
    if (form.country == 'FR' && !RegExp(r'^\d{5}$').hasMatch(postal)) {
      errors['postal'] = 'Code postal invalide (5 chiffres).';
    } else if (postal.length > 20) {
      errors['postal'] = 'Code postal invalide.';
    }
    if (form.city.trim().isEmpty) {
      errors['city'] = 'Veuillez renseigner la ville.';
    }
    final title = form.title.trim();
    if (title.isEmpty) {
      errors['title'] = 'Veuillez saisir un titre.';
    } else if (title.length > ListingDraft.titleMax) {
      errors['title'] = '${ListingDraft.titleMax} caractères au plus.';
    } else if (_hasBrackets(title)) {
      errors['title'] = 'Les signes < et > ne sont pas acceptés.';
    }
    if (form.kind.hasUnit) {
      final hundredths = form.areaHundredths;
      if (hundredths == null || hundredths <= 0) {
        errors['area'] = 'Superficie invalide (exemple : 85,5).';
      } else if (hundredths > WizardForm.areaMax * 100) {
        errors['area'] = 'La superficie ne peut pas dépasser 5 000 m².';
      }
    }
    return errors;
  }

  static Map<String, String> _price(WizardForm form, String currency) {
    final errors = <String, String>{};
    final decimals = Formatters.decimalsFor(currency);
    final price = _amount(form.price, decimals, currency, required: true);
    if (price != null) errors['price'] = price;
    final deposit = _amount(form.deposit, decimals, currency, required: false);
    if (deposit != null) errors['deposit'] = deposit;
    if (!form.monthly) {
      final nights = NumberInput.integer(form.minNights);
      if (nights == null || nights < 1 || nights > 365) {
        errors['minNights'] = 'Entre 1 et 365 nuits.';
      }
    }
    return errors;
  }

  static String? _amount(
    String text,
    int decimals,
    String currency, {
    required bool required,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return required ? 'Montant invalide.' : null;
    if (trimmed.startsWith('-')) return 'Le montant ne peut pas être négatif.';
    final minor = NumberInput.minor(trimmed, decimals: decimals);
    if (minor == null || (required && minor < 1)) return 'Montant invalide.';
    if (minor > ListingDraft.amountMax) {
      return 'Le montant ne peut pas dépasser '
          '${Formatters.money(ListingDraft.amountMax, currency: currency)}.';
    }
    return null;
  }

  static Map<String, String> _rooms(WizardForm form) {
    final errors = <String, String>{};
    if (form.floor < WizardForm.floorMin || form.floor > WizardForm.floorMax) {
      errors['floor'] = 'De ${WizardForm.floorMin} à ${WizardForm.floorMax}.';
    }
    return errors;
  }

  static Map<String, String> _extras(WizardForm form) {
    final description = form.description.trim();
    if (description.length > ListingDraft.descriptionMax) {
      return {
        'description': '${ListingDraft.descriptionMax} caractères au plus.',
      };
    }
    if (_hasBrackets(description)) {
      return {'description': 'Les signes < et > ne sont pas acceptés.'};
    }
    return const {};
  }

  static Map<String, String> _gallery(WizardForm form) => form.photos.isEmpty
      ? {photosKey: 'Veuillez ajouter une image principale pour cette annonce.'}
      : const {};

  static bool _hasBrackets(String text) =>
      text.contains('<') || text.contains('>');
}
