import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Libellé `.lbl` d'un bloc : 13/17 w500, astérisque rouge si obligatoire.
class const BlockLabel({
  super.key,
  required final String label,
  final bool isRequired = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: label,
        style: PlancheText.groupedLabel,
        children: [
          if (isRequired)
            const TextSpan(
              text: '\u00a0*',
              style: TextStyle(color: PlancheColors.error),
            ),
        ],
      ),
      semanticsLabel: isRequired ? '$label, obligatoire' : label,
    );
  }
}

/// Champ `.fld` empilé d'un formulaire groupé : libellé, contenu libre
/// (commutateur, puces, pièce), message d'erreur.
class const FieldBlock({
  super.key,
  required final String label,
  required final Widget child,
  final bool isRequired = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final problem = error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          BlockLabel(label: label, isRequired: isRequired),
          child,
          if (problem != null)
            Semantics(
              liveRegion: true,
              child: Text(problem, style: PlancheText.error),
            ),
        ],
      ),
    );
  }
}

/// Message d'erreur `.err` posé entre deux champs d'un formulaire groupé.
class const GroupError({super.key, required final String message})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(message, style: PlancheText.error),
      ),
    );
  }
}
