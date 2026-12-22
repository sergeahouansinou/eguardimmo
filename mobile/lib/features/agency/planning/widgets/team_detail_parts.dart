import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Carte d'en-tête d'une fiche (`.card.bar`) : cadre blanc, contenu libre.
class const TeamBarCard({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheCard(
    boxed: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

class const TeamBarTitle(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w700,
      color: PlancheColors.text,
    ),
  );
}

/// Section à cadre blanc : titre de section puis lignes clé-valeur.
class const TeamFactsSection({
  super.key,
  required final String title,
  required final List<(String, String)> rows,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSectionHeader(title: title, trailing: trailing),
        PlancheCard(boxed: true, child: PlancheKvrList(rows: rows)),
      ],
    );
  }
}

/// Section à cadre blanc portant un texte libre.
class const TeamTextSection({
  super.key,
  required final String title,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSectionHeader(title: title),
        PlancheCard(
          boxed: true,
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: PlancheColors.text2,
            ),
          ),
        ),
      ],
    );
  }
}
