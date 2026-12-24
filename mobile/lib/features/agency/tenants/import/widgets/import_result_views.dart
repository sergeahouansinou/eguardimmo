import 'package:flutter/material.dart';

import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../models/import_results.dart';
import 'import_icons.dart';

class const ImportSuccessView({super.key, required final ImportSuccess result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final count = result.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: KitLayout.bodyGap,
      children: [
        KitEmpty(
          icon: ImportIcons.done,
          title:
              '$count ${count > 1 ? 'locataires importés' : 'locataire importé'}',
          message: 'Les fiches sont créées. Les e-mails d’invitation ne partent qu’à votre demande.',
        ),
        KitRegister(
          children: [
            for (final person in result.preview) _CreatedRow(person: person),
          ],
        ),
        if (result.more > 0)
          Text(
            '… et ${result.more} ${result.more > 1 ? 'autres fiches' : 'autre fiche'}',
            textAlign: TextAlign.center,
            style: KitText.tiny,
          ),
      ],
    );
  }
}

class const _CreatedRow({required final ImportedPerson person})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: KitColors.accentTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              person.initials,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: KitColors.accentDark,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.title.copyWith(fontSize: 13, height: 18 / 13),
                ),
                if (person.detail.isNotEmpty)
                  Text(
                    person.detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KitText.tiny,
                  ),
              ],
            ),
          ),
          const Text(
            'Créé',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: KitColors.okDark,
            ),
          ),
        ],
      ),
    );
  }
}

class const ImportFailureView({super.key, required final ImportFailure result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final duplicate = result.kind == ImportFailureKind.duplicate;
    final total = result.total;
    final title = duplicate
        ? '$total ${total > 1 ? 'lignes en doublon possible' : 'ligne en doublon possible'}'
        : '$total ${total > 1 ? 'lignes invalides' : 'ligne invalide'}';
    final advice = duplicate
        ? 'Autorisez les doublons pour les créer quand même.'
        : 'Corrigez le fichier puis relancez l’import.';
    return Semantics(
      liveRegion: true,
      child: KitCard(
        children: [
          Row(
            spacing: 8,
            children: [
              const Icon(ImportIcons.error, size: 20, color: KitColors.error),
              Expanded(child: Text(title, style: KitText.title)),
            ],
          ),
          Text(
            'Aucune fiche n’a été créée. $advice',
            style: KitText.sub.copyWith(color: KitColors.text2),
          ),
          for (final problem in result.problems) _ProblemRow(problem: problem),
          if (result.hidden > 0)
            Text(
              '… et ${result.hidden} ${result.hidden > 1 ? 'autres lignes' : 'autre ligne'}',
              style: KitText.tiny,
            ),
        ],
      ),
    );
  }
}

class const _ProblemRow({required final ImportProblem problem})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: KitColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            SizedBox(
              width: 52,
              child: Text(
                'Ligne ${problem.line}',
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w700,
                  color: KitColors.error,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    problem.title,
                    style: KitText.title.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                    ),
                  ),
                  if (problem.hint.isNotEmpty)
                    Text(problem.hint, style: KitText.tiny),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
