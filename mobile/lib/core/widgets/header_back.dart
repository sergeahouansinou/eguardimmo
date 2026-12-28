import 'package:flutter/material.dart';

import 'app_icon_button.dart';

/// Vrai pour un écran empilé sur un autre : il n'a pas la barre d'onglets.
bool isPushedPage(BuildContext context) =>
    ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

/// Retour d'un en-tête racine ouvert par-dessus un autre écran.
class const HeaderBack({super.key, final Color? color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: AppIconButton(
        icon: Icons.arrow_back_ios_new_rounded,
        tooltip: 'Retour',
        color: color,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    ),
  );
}

/// Un état d'attente ou de refus n'a pas d'en-tête : empilé, il garde un retour.
class const PushedFallback({super.key, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => isPushedPage(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SafeArea(bottom: false, child: HeaderBack()),
            Expanded(child: child),
          ],
        )
      : child;
}
