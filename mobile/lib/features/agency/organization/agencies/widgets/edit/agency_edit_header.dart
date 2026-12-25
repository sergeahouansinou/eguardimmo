import 'package:flutter/material.dart';

import '../../../../org_ui/ag_badge.dart';
import '../../../../org_ui/ag_style.dart';
import '../../../models/organization.dart';
import '../agency_thumb.dart';

const _camera = IconData(0xf3f6, fontFamily: 'AuthIcons');

/// Haut de la planche 164 : logo de 88 px avec son bouton appareil photo, nom
/// de l'agence et statut « Active ».
class const AgencyEditHeader({
  super.key,
  required final Organization organization,
  required final bool active,
  required final VoidCallback? onChangeLogo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Row(
        spacing: 2,
        children: [
          SizedBox.square(
            dimension: 100,
            child: Stack(
              children: [
                AgencyThumb(
                  name: organization.name,
                  organization: organization.id,
                  logoVersion: organization.logoVersion,
                  size: 88,
                  radius: 12,
                ),
                if (onChangeLogo != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Tooltip(
                      message: 'Changer le logo',
                      child: Semantics(
                        button: true,
                        label: 'Changer le logo',
                        excludeSemantics: true,
                        child: InkResponse(
                          onTap: onChangeLogo,
                          radius: 24,
                          child: const SizedBox.square(
                            dimension: 44,
                            child: Center(child: _CameraBadge()),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  organization.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.title.copyWith(fontSize: 16, height: 20 / 16),
                ),
                if (active) const AgBadge(label: 'Active', tone: AgTone.ok),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _CameraBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: AgC.accentFill,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [
        BoxShadow(
          color: Color(0x4014202A),
          blurRadius: 6,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: SizedBox.square(
      dimension: 32,
      child: Icon(_camera, size: 16, color: Colors.white),
    ),
  );
}
