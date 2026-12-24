import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/services/phone_launcher.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/widgets/planche/planche.dart';
import '../widgets/about/about_hero.dart';
import '../widgets/about/contact_action.dart';

/// Maquette 41 : « À propos de nous ».
class const AboutScreen({super.key, final AppConfig config = AppConfig.current})
    extends StatelessWidget {
  static const welcome =
      'Bienvenue sur eGuardImmo, votre compagnon intelligent pour la recherche immobilière et la gestion de vos biens : annonces, baux, quittances, loyers et échanges avec vos locataires, au même endroit.';
  static const mission =
      'Notre mission est de simplifier la façon dont vous explorez, louez et gérez vos biens immobiliers, avec des outils fiables, transparents et accessibles depuis votre téléphone.';

  Future<void> _open(
    BuildContext context, {
    required Uri uri,
    required String success,
    required String failure,
  }) async {
    final opened = await context.read<UrlOpener>().open(uri);
    if (!context.mounted) return;
    showPlancheToast(context, opened ? success : failure, warning: !opened);
  }

  Future<void> _call(BuildContext context) async {
    final called = await context.read<PhoneLauncher>().call(
      config.contactPhone,
    );
    if (!context.mounted) return;
    showPlancheToast(
      context,
      called
          ? 'Appel vers ${config.contactPhone}'
          : 'L’appel n’a pas pu être lancé.',
      warning: !called,
    );
  }

  void _push(BuildContext context, String route) =>
      Navigator.of(context).pushNamed<Object?>(route);

  @override
  Widget build(BuildContext context) {
    final year = context.read<AppClock>().now().year;
    return PlancheScaffold(
      title: 'À propos de nous',
      children: [
        const AboutHero(),
        Padding(
          padding: const EdgeInsets.only(top: 38),
          child: Column(
            children: [
              const Text(
                'eGuardImmo',
                style: TextStyle(
                  fontSize: 20,
                  height: 28 / 20,
                  fontWeight: FontWeight.w600,
                  color: PlancheColors.text,
                ),
              ),
              Text('Version ${config.appVersion}', style: PlancheText.t2),
            ],
          ),
        ),
        const _Paragraph(welcome),
        const PlancheSectionHeader(title: 'Notre mission'),
        const _Paragraph(mission),
        const PlancheSectionHeader(title: 'Contact'),
        PlancheList(
          children: [
            PlancheRow(
              overline: 'Téléphone',
              title: config.contactPhone,
              icon: PlancheIcons.phone,
            ),
            PlancheRow(
              overline: 'E-mail',
              title: config.contactEmail,
              icon: PlancheIcons.envelope,
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ContactAction(
                icon: PlancheIcons.chatBubble2Fill,
                color: PlancheColors.accent,
                label: 'WhatsApp',
                onTap: () => _open(
                  context,
                  uri: Uri.https('wa.me', '/${config.contactPhoneDigits}'),
                  success: 'Ouverture de WhatsApp dans le navigateur',
                  failure: 'WhatsApp n’a pas pu être ouvert.',
                ),
              ),
            ),
            Expanded(
              child: ContactAction(
                icon: PlancheIcons.globe,
                color: PlancheColors.accentDark,
                label: 'Site web',
                onTap: () => _open(
                  context,
                  uri: Uri.parse(config.websiteUrl),
                  success: 'Ouverture du site eGuardImmo dans le navigateur',
                  failure: 'Le site n’a pas pu être ouvert.',
                ),
              ),
            ),
            Expanded(
              child: ContactAction(
                icon: PlancheIcons.phone,
                color: PlancheColors.okDark,
                label: 'Appeler',
                onTap: () => _call(context),
              ),
            ),
          ],
        ),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Politique de confidentialité',
              icon: PlancheIcons.shieldLefthalfFill,
              onTap: () => _push(context, RouteName.accountPrivacy),
            ),
            PlancheRow(
              title: 'Service client',
              icon: PlancheIcons.chatBubble2,
              onTap: () => _push(context, RouteName.support),
            ),
          ],
        ),
        Text(
          '© $year eGuardImmo · Tous droits réservés',
          textAlign: TextAlign.center,
          style: PlancheText.t3,
        ),
      ],
    );
  }
}

class const _Paragraph(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          height: 21 / 14,
          color: PlancheColors.text2,
        ),
      ),
    );
  }
}
