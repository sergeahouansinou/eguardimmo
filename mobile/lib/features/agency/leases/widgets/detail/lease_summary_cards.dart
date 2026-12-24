import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_tenancy.dart';
import 'lease_detail_atoms.dart';

class const _IconTile(final IconData icon) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 24,
    child: Center(child: Icon(icon, size: 18, color: KitColors.accentDark)),
  );
}

class const _TitledText({required final String title, final String? subtitle})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          height: 18 / 13,
          fontWeight: FontWeight.w600,
          color: KitColors.text,
        ),
      ),
      if (subtitle != null) Text(subtitle!, style: KitText.tiny),
    ],
  );
}

/// Carte du mandat de gestion qui couvre le bail (.card.bar).
class const LeaseMandateCard({
  super.key,
  required final LeaseMandateLink mandate,
  required final String? mandantName,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: KitColors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: KitColors.border),
    ),
    child: Row(
      spacing: 10,
      children: [
        const _IconTile(LeaseIcons.shield),
        Expanded(
          child: _TitledText(
            title: 'Mandat ${mandate.reference}',
            subtitle: mandantName == null
                ? null
                : 'Propriétaire : $mandantName',
          ),
        ),
        Semantics(
          button: true,
          label: 'Ouvrir le mandat',
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onOpen,
            child: const SizedBox(
              height: 32,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    'Mandat',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: KitColors.accentDark,
                    ),
                  ),
                  Icon(
                    LeaseIcons.chevron,
                    size: 13,
                    color: KitColors.accentDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Carte du contrat signé : date de signature et lien de téléchargement.
class const LeaseSignedCard({
  super.key,
  required final DateTime signedOn,
  required final VoidCallback? onDownload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      const _IconTile(LeaseIcons.signed),
      Expanded(
        child: _TitledText(
          title: 'Contrat signé le ${Formatters.dateLong(signedOn)}',
          subtitle: onDownload == null
              ? 'Aucun fichier signé n’a été joint'
              : 'Fichier joint à la signature',
        ),
      ),
      if (onDownload != null)
        Flexible(
          child: KitTextButton(
            label: 'Télécharger',
            small: true,
            onPressed: onDownload,
          ),
        ),
    ],
  );
}
