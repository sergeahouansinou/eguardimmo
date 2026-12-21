import 'package:flutter/material.dart';

import 'home_style.dart';

/// Titre de section suivi d'un filet ; une barre de progression fine signale
/// un rechargement qui garde les données affichées.
class const HomeSectionTitle({
  super.key,
  required final String title,
  final bool loading = false,
  final VoidCallback? onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.sectionGutter,
        6,
        HomeLayout.sectionGutter,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 32,
            child: LayoutBuilder(
              builder: (context, box) => Row(
                spacing: 12,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * .5),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.text,
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: ColoredBox(
                      color: HomeColors.line,
                      child: SizedBox(height: 1),
                    ),
                  ),
                  if (onMore != null)
                    Semantics(
                      button: true,
                      label: 'Voir plus d’annonces',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onMore,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: box.maxWidth * .35,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 2,
                            children: [
                              Flexible(
                                child: Text(
                                  'Voir plus',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 18 / 13,
                                    fontWeight: FontWeight.w600,
                                    color: HomeColors.accentDark,
                                  ),
                                ),
                              ),
                              Icon(
                                HomeIcons.chevron,
                                size: 16,
                                color: HomeColors.accentDark,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
