import 'package:flutter/material.dart';

import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';

/// Recettes et frais côte à côte, séparés par un filet.
class const TaxFigures({
  super.key,
  required final String receiptsLabel,
  required final String receipts,
  required final String chargesLabel,
  required final String charges,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegGroup(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Figure(label: receiptsLabel, value: receipts),
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: SpColors.line,
              ),
              Expanded(
                child: _Figure(label: chargesLabel, value: charges),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Figure({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            label,
            style: SpText.support.copyWith(fontWeight: FontWeight.w500),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 20,
                height: 28 / 20,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
