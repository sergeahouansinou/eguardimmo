import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';
import '../models/notification_preferences.dart';
import '../viewmodels/preferences_viewmodel.dart';
import 'preference_group_style.dart';

/// Ligne `.pg` : glyphe, nom du groupe, résumé de ses alertes, puis un
/// interrupteur par canal ; un cadenas marque un canal obligatoire.
class const PreferenceGroupRow({
  super.key,
  required final PreferenceGroup group,
  required final PreferencesViewModel viewModel,
  required final double cellWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        child: Row(
          spacing: 8,
          children: [
            PlancheIconTile(
              icon: PreferenceGroupStyle.icon(group.label),
              tone: PreferenceGroupStyle.tone(group.label),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 18 / 13.5,
                      fontWeight: FontWeight.w600,
                      color: PlancheColors.text,
                    ),
                  ),
                  Text(
                    group.summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t3,
                  ),
                ],
              ),
            ),
            for (final channel in NotificationChannel.values)
              _Cell(
                label: '${group.label} · ${channel.label}',
                width: cellWidth,
                value: viewModel.isOn(group, channel),
                locked: viewModel.isLocked(group, channel),
                onChanged: viewModel.saving
                    ? null
                    : (_) => viewModel.toggle(group, channel),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Cell({
  required final String label,
  required final double width,
  required final bool value,
  required final bool locked,
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: locked ? .5 : 1,
            child: PlancheSwitch(
              value: value,
              label: locked ? '$label, obligatoire' : label,
              onChanged: locked ? null : onChanged,
            ),
          ),
          if (locked)
            const Positioned(
              right: 2,
              top: 3,
              child: ExcludeSemantics(
                child: Icon(
                  PlancheIcons.lockFill,
                  size: 11,
                  color: PlancheColors.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
