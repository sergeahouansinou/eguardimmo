import 'package:flutter/material.dart';

import '../../../../core/services/photo_picker.dart';
import '../../shared/planche/planche.dart';
import '../models/inspection_catalog.dart';
import '../models/inspection_element.dart';
import 'inspection_badges.dart';

Future<T?> _sheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext sheet) options,
}) => showPlancheSheet<T>(
  context,
  maxHeightFactor: .62,
  pinnedHeader: true,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle(title),
        Flexible(
          child: SingleChildScrollView(child: Column(children: options(sheet))),
        ),
        PlancheSheetOption(
          label: 'Fermer',
          icon: PlancheIcons.closeCircle,
          muted: true,
          onTap: () => Navigator.of(sheet).pop(),
        ),
      ],
    ),
  ),
);

Future<CatalogEntry?> pickCatalogZone(
  BuildContext context,
  List<CatalogEntry> zones,
  CatalogEntry? current,
) => _sheet<CatalogEntry>(
  context,
  title: 'Sélectionner une zone',
  options: (sheet) => [
    for (final zone in zones)
      PlancheSheetOption(
        label: zone.name,
        sub: zone.floorText,
        icon: PlancheIcons.bed,
        selected: zone.id == current?.id,
        showCheck: true,
        onTap: () => Navigator.of(sheet).pop(zone),
      ),
  ],
);

Future<CatalogEntry?> pickCatalogType(
  BuildContext context,
  List<CatalogEntry> types,
  CatalogEntry? current,
) => _sheet<CatalogEntry>(
  context,
  title: 'Type d’élément',
  options: (sheet) => [
    for (final type in types)
      PlancheSheetOption(
        label: type.name,
        icon: PlancheIcons.cube,
        selected: type.id == current?.id,
        showCheck: true,
        onTap: () => Navigator.of(sheet).pop(type),
      ),
  ],
);

Future<ElementCondition?> pickCondition(
  BuildContext context,
  ElementCondition? current,
) => _sheet<ElementCondition>(
  context,
  title: 'État de l’élément',
  options: (sheet) => [
    for (final condition in ElementCondition.values)
      PlancheSheetOption(
        label: condition.label,
        sub: condition.hint,
        icon: condition.icon,
        iconColor: condition.iconTone.iconColor,
        selected: condition == current,
        showCheck: true,
        onTap: () => Navigator.of(sheet).pop(condition),
      ),
  ],
);

Future<PhotoSource?> pickPhotoSource(BuildContext context) =>
    _sheet<PhotoSource>(
      context,
      title: 'Ajouter une photo',
      options: (sheet) => [
        PlancheSheetOption(
          label: 'Prendre une photo',
          icon: PlancheIcons.camera,
          onTap: () => Navigator.of(sheet).pop(PhotoSource.camera),
        ),
        PlancheSheetOption(
          label: 'Galerie',
          icon: PlancheIcons.photo,
          onTap: () => Navigator.of(sheet).pop(PhotoSource.gallery),
        ),
      ],
    );
