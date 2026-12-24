import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import '../models/report_detail.dart';
import 'finance_format.dart';
import 'finance_kit.dart';

class const ReportUnitsTab({super.key, required final ReportDetail report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final figures = report.unitFigures;
    if (figures.isEmpty) {
      return const _Empty('Aucun bien sur ce relevé.');
    }
    return FinanceCard(
      child: Column(
        children: [
          for (var i = 0; i < figures.length; i++) ...[
            if (i > 0) const FinanceRule(),
            _UnitBlock(figures: figures[i]),
          ],
        ],
      ),
    );
  }
}

class const _UnitBlock({required final ReportUnitFigures figures})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tenants = figures.unit.tenants.join(', ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      figures.unit.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 20 / 13,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.text,
                      ),
                    ),
                    if (tenants.isNotEmpty)
                      Text(
                        tenants,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.tiny,
                      ),
                  ],
                ),
              ),
              if (figures.net case final net?)
                Text(net.text, style: SpText.amount),
            ],
          ),
          _UnitLine('Loyer encaissé', figures.collected.text),
          _UnitLine(
            'Honoraires (TTC)',
            figures.fees == null ? '—' : FinanceFormat.outflow(figures.fees!),
            color: HomeColors.error,
          ),
          _UnitLine(
            'Travaux',
            figures.works == null ? '—' : FinanceFormat.outflow(figures.works!),
            color: HomeColors.error,
            last: true,
          ),
        ],
      ),
    );
  }
}

class const _UnitLine(
  final String label,
  final String value, {
  final Color color = HomeColors.text,
  final bool last = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: SpColors.line)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 8,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                height: 20 / 13,
                color: HomeColors.muted,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              fontWeight: FontWeight.w600,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}

class const ReportMovementsTab({super.key, required final ReportDetail report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final movements = report.movements;
    if (movements.isEmpty) {
      return const _Empty('Aucun mouvement sur ce relevé.');
    }
    return FinanceCard(
      child: Column(
        children: [
          for (var i = 0; i < movements.length; i++) ...[
            if (i > 0) const FinanceRule(),
            _MovementRow(movement: movements[i]),
          ],
        ],
      ),
    );
  }
}

class const _MovementRow({required final ReportMovement movement})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = movement.line;
    final place = movement.place;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          spacing: 10,
          children: [
            SizedBox(
              width: 44,
              child: Text(
                FinanceFormat.dayMonth(line.date),
                style: SpText.tiny,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      fontWeight: FontWeight.w500,
                      color: HomeColors.text,
                    ),
                  ),
                  if (place != null)
                    Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpText.tiny,
                    ),
                ],
              ),
            ),
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  line.credit
                      ? FinanceFormat.plus(line.amount)
                      : FinanceFormat.minus(line.amount),
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w700,
                    color: line.credit ? SpColors.okDark : HomeColors.error,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const ReportReceiptsTab({super.key, required final ReportDetail report})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final receipts = report.receipts;
    if (receipts.isEmpty) {
      return const _Empty('Aucune quittance sur ce relevé.');
    }
    return FinanceCard(
      child: Column(
        children: [
          for (var i = 0; i < receipts.length; i++) ...[
            if (i > 0) const FinanceRule(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                spacing: 12,
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      SpIcons.receipt,
                      size: 24,
                      color: HomeColors.accentDark,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          receipts[i].number,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 20 / 13,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text,
                          ),
                        ),
                        Text(
                          'Émise le ${FinanceFormat.fullDate(receipts[i].issuedOn)}',
                          style: SpText.tiny,
                        ),
                      ],
                    ),
                  ),
                  const FinanceTag(label: 'Payée', color: SpColors.okDark),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class const _Empty(final String message) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(message, textAlign: TextAlign.center, style: SpText.support),
  );
}
