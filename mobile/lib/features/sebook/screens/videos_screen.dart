import 'package:flutter/material.dart';

import '../widgets/home/home_header.dart';
import '../widgets/home/home_style.dart';

/// Onglet Vidéos : le service ne publie pas encore de vidéos d'annonces,
/// l'écran l'indique au lieu d'afficher de faux contenus.
class const VideosScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(subtitle: 'Vidéos des agences'),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: HomeColors.accentTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          HomeIcons.videoOff,
                          size: 32,
                          color: HomeColors.accentDark,
                        ),
                      ),
                      Semantics(
                        header: true,
                        child: const Text(
                          'Aucune vidéo pour le moment',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            height: 24 / 16,
                            fontWeight: FontWeight.w600,
                            color: HomeColors.text,
                          ),
                        ),
                      ),
                      const Text(
                        'Les visites filmées des agences apparaîtront ici dès qu’elles seront publiées.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 20 / 13,
                          color: HomeColors.muted,
                        ),
                      ),
                    ],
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
