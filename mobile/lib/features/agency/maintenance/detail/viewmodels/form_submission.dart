import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';

/// Résultat d'une écriture dans un formulaire : le message du serveur reste
/// affiché, et ses erreurs de champ se lisent sous les champs concernés.
mixin FormSubmission<T extends StatefulWidget> on State<T> {
  String? formError;
  Map<String, List<String>> fieldErrors = const {};

  String? fieldError(String key) {
    final messages = fieldErrors[key];
    return messages == null || messages.isEmpty ? null : messages.join(' ');
  }

  /// Erreurs de champ dont la clé ne correspond à aucun champ affiché.
  List<String> unplacedErrors(Set<String> shown) => [
    for (final entry in fieldErrors.entries)
      if (!shown.contains(entry.key)) ...entry.value,
  ];

  void clearErrors() => setState(() {
    formError = null;
    fieldErrors = const {};
  });

  Future<bool> submit(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    setState(() {
      formError = null;
      fieldErrors = const {};
    });
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
        return true;
      case WriteRefused(:final message, fieldErrors: final fields):
        setState(() {
          formError = message;
          fieldErrors = fields;
        });
      case WriteIgnored():
        break;
    }
    return false;
  }
}
