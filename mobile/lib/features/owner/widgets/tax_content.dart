import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_layout.dart';
import '../models/tax_statement.dart';
import 'paper_note.dart';
import 'paper_section_head.dart';
import 'tax_document_row.dart';
import 'tax_figures.dart';
import 'tax_format.dart';
import 'tax_line_rows.dart';
import 'tax_net_figure.dart';
import 'tax_property_rows.dart';
import 'tax_regime.dart';
import 'tax_warning_card.dart';

/// Corps de l'écran 206 pour l'année choisie, dans l'ordre de la planche.
class const TaxContent({
  super.key,
  required final TaxStatement statement,
  required final Future<void> Function() onRefresh,
  required final bool busy,
  required final void Function(Rect? origin)? onDownload,
}) extends StatelessWidget {
  List<TaxLine> get _shownLines => [
    for (final line in statement.totals)
      if (line.rounded.minor != 0 || line.code == '263') line,
  ];

  @override
  Widget build(BuildContext context) {
    final net = statement.totalOf('263');
    final receipts = statement.totalOf('215');
    final charges = statement.totalOf('261');
    final published = statement.summary.publishedAt;
    final lines = _shownLines;
    return SpScroll(
      top: 0,
      gap: 12,
      onRefresh: onRefresh,
      children: [
        if (net != null)
          TaxNetFigure(
            year: statement.incomeYear,
            net: net,
            reference: [
              'Ligne 263 du formulaire 2044',
              if (published != null)
                'Publié le ${Formatters.dateLong(published.toLocal())}',
            ].join(' · '),
          ),
        if (receipts != null && charges != null)
          TaxFigures(
            receiptsLabel: 'Total des recettes',
            receipts: TaxFormat.money(receipts),
            chargesLabel: 'Frais, charges et intérêts',
            charges: TaxFormat.money(charges),
          ),
        const PaperSectionHead(title: 'Régime d’imposition'),
        TaxRegime(micro: statement.micro),
        if (statement.warnings.isNotEmpty)
          TaxWarningCard(messages: statement.warnings),
        if (statement.properties.isNotEmpty) ...[
          const PaperSectionHead(title: 'Par bien', ruled: false),
          TaxPropertyRows(properties: statement.properties),
        ],
        if (lines.isNotEmpty) ...[
          const PaperSectionHead(title: 'Détail des lignes', ruled: false),
          TaxLineRows(lines: lines),
        ],
        const PaperNote(
          text: 'Montants arrondis à l’euro, à reporter sur votre déclaration. Cette synthèse est une aide au calcul : elle ne remplace pas le conseil d’un expert-comptable et ne dépose rien auprès de l’administration.',
        ),
        if (statement.summary.hasPdf) ...[
          const PaperSectionHead(title: 'Documents fiscaux', ruled: false),
          TaxDocumentRow(
            title: 'Récapitulatif revenus fonciers ${statement.incomeYear}',
            meta: [
              'Formulaire 2044',
              'PDF',
              if (published != null)
                'publié le ${Formatters.dateLong(published.toLocal())}',
            ].join(' · '),
            busy: busy,
            onDownload: onDownload,
          ),
        ],
        const PaperNote(
          text: 'L’agence publie le récapitulatif d’une année après sa clôture, en début d’année suivante.',
        ),
      ],
    );
  }
}
