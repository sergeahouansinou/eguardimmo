import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/services/app_logger.dart';
import '../../../../../../core/services/attachment_picker.dart';
import '../../../../../../core/services/photo_picker.dart';
import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../models/expense_input.dart';
import 'expense_icons.dart';

enum ProofSource(final String label, final IconData icon) {
  camera('Prendre une photo', ExpenseIcons.camera),
  gallery('Choisir une image', ExpenseIcons.attach),
  file('Choisir un fichier PDF', ExpenseIcons.ledger),
}

sealed class const ProofPick();

final class const ProofPicked(final ExpenseDocument document) extends ProofPick;

final class const ProofRefused(final String message) extends ProofPick;

abstract final class ProofMessages() {
  static const tooLarge = 'Le fichier dépasse 10 Mo.';
  static const unsupported =
      'Format non pris en charge : joignez un PDF ou une image JPEG, PNG ou WebP.';
  static const denied =
      'L’accès aux photos est refusé. Autorisez-le dans les réglages de l’appareil.';
  static const unavailable = 'Le sélecteur n’est pas disponible.';
}

Future<ProofSource?> askProofSource(BuildContext context) =>
    showAppSheet<ProofSource>(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Joindre un justificatif',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final source in ProofSource.values)
            InkWell(
              onTap: () => Navigator.of(sheetContext).pop(source),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        source.icon,
                        size: 20,
                        color: sheetContext.palette.textSubtle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        source.label,
                        style: Theme.of(sheetContext).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

/// Choisit un justificatif à la source demandée, puis contrôle son format
/// réel et sa taille sur les octets. Null quand la personne annule.
Future<ProofPick?> pickProof(
  BuildContext context,
  ProofSource source, {
  AppLogger logger = const AppLogger(),
}) async {
  final photos = context.read<PhotoPicker>();
  final files = context.read<AttachmentPicker>();
  try {
    final PickedAttachment? picked;
    switch (source) {
      case ProofSource.camera || ProofSource.gallery:
        final photo = await photos.pick(
          source == ProofSource.camera
              ? PhotoSource.camera
              : PhotoSource.gallery,
        );
        picked = photo == null
            ? null
            : (bytes: photo.bytes, name: photo.name, mimeType: '');
      case ProofSource.file:
        picked = (await files.pick(extensions: {'pdf'})).firstOrNull;
    }
    if (picked == null) return null;
    if (picked.bytes.length > ExpenseDocument.maxBytes) {
      return const ProofRefused(ProofMessages.tooLarge);
    }
    final document = ExpenseDocument.tryOf(picked.bytes, name: picked.name);
    return document == null
        ? const ProofRefused(ProofMessages.unsupported)
        : ProofPicked(document);
  } on PlatformException catch (failure, stack) {
    logger.error(
      'Sélection de justificatif impossible',
      error: failure,
      stack: stack,
    );
    return ProofRefused(
      failure.code.contains('access_denied')
          ? ProofMessages.denied
          : ProofMessages.unavailable,
    );
  }
}
