import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import 'owner_icons.dart';
import 'owner_text.dart';

const endReasonLimit = 1000;

/// Demande de fin de mandat : motif facultatif de 1 000 caractères au plus.
/// Renvoie le motif saisi (vide si aucun), ou `null` si la personne renonce.
Future<String?> showEndMandateDialog(
  BuildContext context, {
  required String reference,
  required int unitCount,
}) => showDialog<String>(
  context: context,
  barrierColor: const Color(0x6614202A),
  builder: (_) => _EndMandateDialog(reference: reference, unitCount: unitCount),
);

class const _EndMandateDialog({
  required final String reference,
  required final int unitCount,
}) extends StatefulWidget {
  @override
  State<_EndMandateDialog> createState() => _EndMandateDialogState();
}

class _EndMandateDialogState() extends State<_EndMandateDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = endReasonLimit - _reason.text.characters.length;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      backgroundColor: HomeColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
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
                      OwnerIcons.alert,
                      size: 23,
                      color: HomeColors.error,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Fin du mandat',
                      style: TextStyle(
                        fontSize: 18,
                        height: 24 / 18,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Vous demandez à l’agence de mettre fin au mandat ${widget.reference} (${widget.unitCount} ${plural(widget.unitCount, 'bien', 'biens')}). Elle vous répondra ; rien n’est résilié automatiquement.',
              style: SpText.body.copyWith(color: HomeColors.text2),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: HomeColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HomeColors.control),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Motif (facultatif)',
                      style: TextStyle(
                        fontSize: 13,
                        height: 17 / 13,
                        fontWeight: FontWeight.w500,
                        color: HomeColors.text2,
                      ),
                    ),
                    TextField(
                      controller: _reason,
                      minLines: 3,
                      maxLines: 5,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(endReasonLimit),
                      ],
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 20 / 15,
                        color: HomeColors.text,
                      ),
                      decoration: const InputDecoration(
                        hintText:
                            'Pourquoi souhaitez-vous mettre fin au mandat ?',
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.only(top: 6),
                        hintStyle: TextStyle(color: HomeColors.muted),
                      ),
                    ),
                    Text(
                      '$left ${plural(left, 'caractère restant', 'caractères restants')}',
                      style: SpText.tiny,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            SpButton(
              label: 'Envoyer la demande',
              danger: true,
              onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
            ),
            SpTextButton(
              label: 'Annuler',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
