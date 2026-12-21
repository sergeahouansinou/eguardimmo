import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';

/// Invitation à l'espace locataire : l'adresse proposée est celle de la fiche,
/// modifiable ; le serveur vérifie qu'elle appartient bien au locataire.
class const InviteSheet({super.key, final String initialEmail = ''})
    extends StatefulWidget {
  @override
  State<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState() extends State<InviteSheet> {
  late final _email = TextEditingController(text: widget.initialEmail);
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Inviter à l’espace locataire',
    submitLabel: 'Envoyer l’invitation',
    error: _error,
    onSubmit: () {
      final email = _email.text.trim();
      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        setState(() => _error = 'Saisissez une adresse e-mail valide.');
        return;
      }
      Navigator.of(context).pop(email);
    },
    children: [
      AppTextField(
        label: 'Adresse e-mail',
        placeholder: 'Ex. : camille.hernandez@example.com',
        controller: _email,
        keyboardType: TextInputType.emailAddress,
      ),
    ],
  );
}
