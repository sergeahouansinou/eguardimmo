import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Vignette d'une photo d'élément : chargée avec le jeton, gardée en mémoire,
/// agrandie au toucher. Un échec laisse la vignette neutre, jamais d'erreur
/// muette : le toucher relance le chargement.
class const InspectionPhotoThumb({
  super.key,
  required final Future<Uint8List> Function() load,
  final String label = 'Photo de l’élément',
  final double size = 56,
}) extends StatefulWidget {
  @override
  State<InspectionPhotoThumb> createState() => _InspectionPhotoThumbState();
}

class _InspectionPhotoThumbState() extends State<InspectionPhotoThumb> {
  late Future<Uint8List> _bytes = widget.load();

  Future<void> _open(Uint8List bytes) => showPlancheSheet<void>(
    context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            cacheWidth: 1600,
            semanticLabel: widget.label,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      final failed = snapshot.hasError;
      return Semantics(
        button: true,
        label: failed ? 'Photo indisponible, réessayer' : widget.label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: bytes != null
              ? () => _open(bytes)
              : failed
              ? () => setState(() => _bytes = widget.load())
              : null,
          child: PlancheThumb(
            size: widget.size,
            child: bytes == null
                ? Icon(
                    failed ? PlancheIcons.warning : PlancheIcons.photo,
                    size: widget.size * .4,
                    color: PlancheColors.muted,
                  )
                : Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    cacheWidth: (widget.size * 3).round(),
                    errorBuilder: (_, _, _) => Icon(
                      PlancheIcons.warning,
                      size: widget.size * .4,
                      color: PlancheColors.muted,
                    ),
                  ),
          ),
        ),
      );
    },
  );
}
