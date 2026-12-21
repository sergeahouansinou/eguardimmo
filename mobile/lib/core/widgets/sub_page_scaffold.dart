import 'package:flutter/material.dart';

import '../routes/page_routes.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'app_icon_button.dart';

/// Page secondaire d'un profil : barre fine (retour, titre, action), puis
/// contenu. Sans historique, le retour mène à l'accueil du profil ; posée
/// comme onglet de la coquille, elle n'a pas de retour.
class const SubPageScaffold({
  super.key,
  required final String title,
  required final String fallbackRoute,
  required final Widget body,
  final Widget? bottom,
  final Widget? action,
  final Widget? footer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isTab = ModalRoute.of(context) is ShellRoute;
    return Scaffold(
      bottomNavigationBar: switch (footer) {
        final footer? => DecoratedBox(
          decoration: BoxDecoration(
            color: p.navBackground,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.sm,
                AppSpacing.screenGutter,
                0,
              ),
              child: footer,
            ),
          ),
        ),
        null => null,
      },
      body: SafeArea(
        bottom: footer == null && !isTab,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.navBackground,
                border: bottom == null
                    ? Border(bottom: BorderSide(color: p.border))
                    : null,
              ),
              child: SizedBox(
                height: AppSpacing.headerBarHeight,
                child: Row(
                  children: [
                    SizedBox(
                      width: isTab ? AppSpacing.screenGutter : AppSpacing.xs,
                    ),
                    if (!isTab)
                      AppIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Retour',
                        color: p.link,
                        onPressed: () => Navigator.canPop(context)
                            ? Navigator.pop(context)
                            : Navigator.pushReplacementNamed<Object?, Object?>(
                                context,
                                fallbackRoute,
                              ),
                      ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                    ?action,
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ),
              ),
            ),
            ?bottom,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
