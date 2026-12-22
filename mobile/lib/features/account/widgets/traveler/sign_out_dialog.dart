import 'package:flutter/material.dart';

import '../../../sebook/widgets/home/home_style.dart';
import '../../../sebook/widgets/public/public_controls.dart';
import '../../../sebook/widgets/public/public_style.dart';
import 'account_style.dart';

/// Dialogue « Attention » de la déconnexion. Renvoie vrai si l'utilisateur
/// confirme.
Future<bool> confirmSignOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x6614202A),
    builder: (_) => const _SignOutDialog(),
  );
  return confirmed ?? false;
}

class const _SignOutDialog() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: HomeColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Semantics(
              header: true,
              child: const Row(
                spacing: 8,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      AccountIcons.attention,
                      size: 23,
                      color: PublicColors.dark,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Attention',
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              'Vous êtes sur le point de vous déconnecter, voulez-vous continuer ?',
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: HomeColors.text2,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: PublicButton(
                      label: 'Non',
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  Expanded(
                    child: PublicButton(
                      label: 'Oui, continuer',
                      filled: true,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
