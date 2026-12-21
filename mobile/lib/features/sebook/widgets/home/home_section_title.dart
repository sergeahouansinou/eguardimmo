import 'package:flutter/material.dart';

import 'home_style.dart';

/// Titre de section suivi d'un filet ; une barre de progression fine signale
/// un rechargement qui garde les données affichées.
class const HomeSectionTitle({
  super.key,
  required final String title,
  final bool loading = false,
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
            child: Row(
              spacing: 12,
              children: [
                Flexible(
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
              ],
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
