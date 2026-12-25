import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_style.dart';

/// Liste vide : pastille de 72 px, titre de 15 px et phrase d'aide de 12 px.
class const StockEmpty({
  super.key,
  required final String title,
  required final String message,
  required final Widget icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: EgBrightness.pick(
              const Color(0xFFF1F9FB),
              EgTokens.darkActionSubtle,
            ),
            shape: BoxShape.circle,
          ),
          child: icon,
        ),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AgText.of(15, 20, weight: FontWeight.w600),
          ),
        ),
        Text(message, textAlign: TextAlign.center, style: AgText.small),
      ],
    ),
  );
}

/// « Afficher plus » sous une liste paginée, ou le message d'échec de la page.
class const StockMoreButton({
  super.key,
  required final bool busy,
  required final VoidCallback onPressed,
  final String? failure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    children: [
      if (failure != null)
        Text(
          failure!,
          textAlign: TextAlign.center,
          style: AgText.of(12, 16, color: AgColors.error),
        ),
      if (busy)
        const Padding(
          padding: EdgeInsets.all(10),
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        )
      else
        Semantics(
          button: true,
          label: 'Afficher plus',
          excludeSemantics: true,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: Center(child: Text('Afficher plus', style: AgText.link)),
            ),
          ),
        ),
    ],
  );
}
