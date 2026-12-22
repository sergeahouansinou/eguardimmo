import 'package:flutter/material.dart';

import '../../spaces/widgets/space_style.dart';
import 'finance_kit.dart';

enum PayoutStep() {
  done,
  upcoming,
  failed,
}

class const TimelineStep({
  required final String label,
  required final PayoutStep state,
  final String? caption,
}) {}

/// Suivi vertical d'un virement : pastille, libellé, date et trait de liaison.
class const PayoutTimeline({super.key, required final List<TimelineStep> steps})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < steps.length; i++)
        _Step(step: steps[i], last: i == steps.length - 1),
    ],
  );
}

class const _Step({required final TimelineStep step, required final bool last})
    extends StatelessWidget {
  Color get _color => switch (step.state) {
    PayoutStep.done => SpColors.okDark,
    PayoutStep.upcoming => SpColors.dot,
    PayoutStep.failed => HomeColors.error,
  };

  Widget get _marker => switch (step.state) {
    PayoutStep.done => Icon(FinanceIcons.published, size: 16, color: _color),
    PayoutStep.upcoming => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _color, width: 1.5),
      ),
      child: const SizedBox.square(dimension: 14),
    ),
    PayoutStep.failed => Icon(FinanceIcons.returned, size: 16, color: _color),
  };

  @override
  Widget build(BuildContext context) {
    final caption = step.caption;
    return Semantics(
      container: true,
      label: [step.label, ?caption].join(', '),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 24,
                child: Column(
                  children: [
                    SizedBox.square(
                      dimension: 24,
                      child: Center(child: _marker),
                    ),
                    if (!last)
                      Expanded(
                        child: Container(width: 2, color: SpColors.line),
                      ),
                  ],
                ),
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
                      style: const TextStyle(
                        fontSize: 13,
                        height: 20 / 13,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.text,
                      ),
                    ),
                    if (caption != null) Text(caption, style: SpText.tiny),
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
