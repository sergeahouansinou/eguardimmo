import 'package:flutter/widgets.dart';

import '../../../core/widgets/planche/planche.dart';

enum ProStatus(final String wire) {
  pending('pending'),
  rejected('rejected'),
  approved('approved');

  static ProStatus parse(String wire) {
    for (final status in values) {
      if (status.wire == wire) return status;
    }
    throw FormatException('Statut de demande inconnu : « $wire »');
  }
}

enum ProKind(final String wire, final String label) {
  agency('agency', 'Agence immobilière'),
  individual('individual', 'Bailleur particulier');

  static ProKind parse(String wire) {
    for (final kind in values) {
      if (kind.wire == wire) return kind;
    }
    throw FormatException('Type de demande inconnu : « $wire »');
  }
}

enum ProSector(final String wire, final String label, final IconData icon) {
  realEstate('real_estate', 'Immobilier', PlancheIcons.house),
  interiorDesign(
    'interior_design',
    'Aménagement et décoration',
    PlancheIcons.paintbrush,
  ),
  construction('construction', 'BTP et construction', PlancheIcons.hammer),
  development(
    'development',
    'Promotion immobilière',
    PlancheIcons.building2Fill,
  ),
  other('other', 'Autre', PlancheIcons.ellipsis);

  static ProSector parse(String wire) {
    for (final sector in values) {
      if (sector.wire == wire) return sector;
    }
    throw FormatException('Secteur inconnu : « $wire »');
  }
}

enum VatRegime(final String wire, final String label) {
  normal('normal', 'TVA normale'),
  franchise('franchise', 'Franchise en base');

  static VatRegime parse(String wire) {
    for (final regime in values) {
      if (regime.wire == wire) return regime;
    }
    throw FormatException('Régime de TVA inconnu : « $wire »');
  }
}

enum ProDocument(final String wire, final int maxBytes, final bool pdf) {
  identity('identity_document', 5 * 1024 * 1024, true),
  photo('identity_photo', 3 * 1024 * 1024, false),
  logo('logo', 2 * 1024 * 1024, false),
  registration('registration_document', 5 * 1024 * 1024, true);

  String get maxLabel => '${maxBytes ~/ (1024 * 1024)} Mo';
}
