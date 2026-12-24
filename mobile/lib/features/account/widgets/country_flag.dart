import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Drapeau `.lng-fl` (40×28, rayon 6 ; `small` 20×14, rayon 3). Les planches
/// ne fournissent que dix drapeaux : les autres pays gardent la tuile de leur
/// code ISO, comme l'écran de connexion.
class const CountryFlag({
  super.key,
  required final String code,
  final bool small = false,
}) extends StatelessWidget {
  static const english = 'ENG';
  static const _files = {
    'BE': 'be',
    'BJ': 'bj',
    'CA': 'ca',
    'CH': 'ch',
    'CI': 'ci',
    'CM': 'cm',
    'FR': 'fr',
    'LU': 'lu',
    'SN': 'sn',
    'TG': 'tg',
    english: 'england',
  };

  static bool has(String code) => _files.containsKey(code.toUpperCase());

  @override
  Widget build(BuildContext context) {
    final width = small ? 20.0 : 40.0;
    final height = small ? 14.0 : 28.0;
    final radius = BorderRadius.circular(small ? 3 : 6);
    final iso = code.toUpperCase();
    final file = _files[iso];
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: width,
          height: height,
          child: file != null
              ? Image.asset('assets/img/flags/$file.png', fit: BoxFit.cover)
              : ColoredBox(
                  color: PlancheColors.surface,
                  child: Center(
                    child: Text(
                      iso,
                      style: TextStyle(
                        fontSize: small ? 8 : 11,
                        fontWeight: FontWeight.w600,
                        color: PlancheColors.text2,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
