import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/phone_launcher.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/support_availability.dart';
import '../services/support_service.dart';

enum ContactWay(final String label, final IconData icon, final String pending) {
  whatsapp('WhatsApp', PlancheIcons.chatBubbleFill, 'Ouverture de WhatsApp…'),
  phone('Appel téléphonique', PlancheIcons.phoneFill, 'Appel en cours…'),
  email('E-mail', PlancheIcons.envelopeFill, 'Ouverture de votre messagerie…'),
}

/// Maquette 53 : feuille « Nous contacter » (WhatsApp, appel, e-mail). Les
/// coordonnées viennent de la configuration, les horaires du serveur.
Future<void> showServiceClientSheet(
  BuildContext context, {
  AppConfig config = AppConfig.current,
}) async {
  final launcher = context.read<PhoneLauncher>();
  final opener = context.read<UrlOpener>();
  final way = await showPlancheSheet<ContactWay>(
    context,
    title: 'Nous contacter',
    subtitle: 'Notre équipe est à votre écoute.',
    builder: (sheet) => _Ways(config: config),
  );
  if (way == null || !context.mounted) return;
  showPlancheToast(context, way.pending);
  final done = switch (way) {
    ContactWay.whatsapp => await opener.open(
      Uri.https('wa.me', '/${config.contactPhoneDigits}'),
    ),
    ContactWay.phone => await launcher.call(config.contactPhone),
    ContactWay.email => await opener.open(
      Uri(scheme: 'mailto', path: config.contactEmail),
    ),
  };
  if (done || !context.mounted) return;
  showPlancheToast(context, switch (way) {
    ContactWay.whatsapp => 'WhatsApp n’a pas pu être ouvert.',
    ContactWay.phone => 'L’appel n’a pas pu être lancé.',
    ContactWay.email => 'Aucune messagerie n’a pu être ouverte.',
  }, warning: true);
}

class const _Ways({required final AppConfig config}) extends StatefulWidget {
  @override
  State<_Ways> createState() => _WaysState();
}

class _WaysState() extends State<_Ways> {
  late final Future<SupportAvailability> _availability = context
      .read<SupportService>()
      .status();

  String _sub(ContactWay way) => switch (way) {
    ContactWay.whatsapp || ContactWay.phone => widget.config.contactPhone,
    ContactWay.email => widget.config.contactEmail,
  };

  @override
  Widget build(BuildContext context) {
    return PlancheSheetPanel(
      children: [
        for (final way in ContactWay.values)
          _Contact(
            way: way,
            subtitle: _sub(way),
            onTap: () => Navigator.of(context).pop(way),
          ),
        FutureBuilder<SupportAvailability>(
          future: _availability,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data != null) {
              return PlancheNote(
                icon: PlancheIcons.clock,
                text: '${data.hoursLabel}. ${data.responseLabel}.',
              );
            }
            if (snapshot.hasError) {
              return const PlancheNote(
                icon: PlancheIcons.clock,
                text: 'Les horaires du support sont indisponibles.',
              );
            }
            return const SizedBox.shrink();
          },
        ),
        Center(
          child: PlancheTextButton(
            label: 'Fermer',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

class const _Contact({
  required final ContactWay way,
  required final String subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onTap,
      minWidth: 0,
      fill: true,
      focusRadius: 12,
      semanticLabel: '${way.label}, $subtitle',
      builder: (context, pressed) => DecoratedBox(
        decoration: BoxDecoration(
          color: pressed ? PlancheColors.pressed : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: PlancheColors.accentTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(way.icon, size: 22, color: PlancheColors.accent),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(way.label, style: PlancheText.t1),
                    Text(subtitle, style: PlancheText.t2),
                  ],
                ),
              ),
              const ExcludeSemantics(
                child: Icon(
                  PlancheIcons.chevronRight,
                  size: 16,
                  color: PlancheColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
