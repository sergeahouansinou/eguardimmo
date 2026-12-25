import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../models/pro_application.dart';
import '../../models/pro_enums.dart';
import '../../utils/pro_dates.dart';

enum _Mark() {
  done,
  current,
  bad,
  future,
}

class const _Step({
  required final _Mark mark,
  required final String label,
  required final String detail,
}) {}

/// « Suivi du dossier » : trois étapes sur une ligne verticale ; chaque pastille
/// de 24 px dit où en est la demande.
class const RequestTimeline({
  super.key,
  required final ProApplication application,
}) extends StatelessWidget {
  List<_Step> _steps() {
    final reviewed = application.reviewedAt;
    final trial = application.trialEndsAt;
    final sent = _Step(
      mark: _Mark.done,
      label: 'Dossier envoyé',
      detail: ProDates.sent(application.submittedAt),
    );
    return switch (application.status) {
      ProStatus.pending => [
        sent,
        const _Step(
          mark: _Mark.current,
          label: 'Vérification des documents',
          detail: 'En cours · 24 à 48 h',
        ),
        const _Step(
          mark: _Mark.future,
          label: 'Espace professionnel créé',
          detail: 'Essai gratuit de 15 jours',
        ),
      ],
      ProStatus.rejected => [
        sent,
        _Step(
          mark: _Mark.bad,
          label: 'Vérification des documents',
          detail: reviewed == null
              ? 'Refusée'
              : 'Refusée le ${ProDates.day(reviewed)}',
        ),
        const _Step(
          mark: _Mark.future,
          label: 'Espace professionnel créé',
          detail: 'En attente de correction',
        ),
      ],
      ProStatus.approved => [
        sent,
        _Step(
          mark: _Mark.done,
          label: 'Vérification des documents',
          detail: reviewed == null
              ? 'Validée'
              : 'Validée le ${ProDates.day(reviewed)}',
        ),
        _Step(
          mark: _Mark.done,
          label: 'Espace professionnel créé',
          detail: trial == null
              ? 'Essai gratuit de 15 jours'
              : 'Essai gratuit jusqu’au ${ProDates.day(trial)}',
        ),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps();
    return PlancheCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < steps.length; i++)
            _StepRow(step: steps[i], last: i == steps.length - 1),
        ],
      ),
    );
  }
}

class const _StepRow({required final _Step step, required final bool last})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (fill, ink, icon) = switch (step.mark) {
      _Mark.done => (
        PlancheColors.accentFill,
        PlancheColors.onAccent,
        PlancheIcons.checkmark,
      ),
      _Mark.current => (
        PlancheColors.warningTint,
        EgBrightness.pick(PlancheColors.nightFill, PlancheColors.text),
        PlancheIcons.clock,
      ),
      _Mark.bad => (
        PlancheColors.errorFill,
        PlancheColors.onAccent,
        PlancheIcons.xmark,
      ),
      _Mark.future => (
        PlancheColors.surface,
        PlancheColors.muted,
        PlancheIcons.circle,
      ),
    };
    return Semantics(
      container: true,
      label: '${step.label}, ${step.detail}',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 14, color: ink),
                  ),
                  if (!last)
                    Expanded(
                      child: SizedBox(
                        width: 2,
                        child: ColoredBox(color: PlancheColors.line),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.label,
                      style: PlancheText.t1.copyWith(fontSize: 13),
                    ),
                    Text(step.detail, style: PlancheText.t2),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
