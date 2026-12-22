import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Feuille de dictée : la dictée se fait avec le micro du clavier, la phrase
/// est ensuite lue pour remplir le formulaire.
Future<String?> showDictationSheet(BuildContext context) =>
    showPlancheSheet<String>(context, builder: (_) => const _DictationSheet());

class const _DictationSheet() extends StatefulWidget {
  @override
  State<_DictationSheet> createState() => _DictationSheetState();
}

class _DictationSheetState() extends State<_DictationSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PlancheSheetTitle('Dicter une tâche'),
        PlancheSheetBody(
          children: [
            PlancheTextInput(
              controller: _text,
              boxed: true,
              maxLines: 3,
              maxLength: 200,
              hint: 'Ex. Relever les compteurs d’eau demain, pour Samson',
              semanticLabel: 'Phrase dictée',
              onChanged: (_) => setState(() {}),
            ),
            const PlancheNote(
              text: 'Touchez le micro du clavier pour dicter : le titre, l’échéance et le responsable sont repris.',
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Expanded(
                  child: PlancheButton(
                    label: 'Appliquer',
                    onPressed: _text.text.trim().isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_text.text),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
