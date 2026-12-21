import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/sub_page_scaffold.dart';

class const HelpScreen({super.key, required final AppConfig config})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Aide et support',
      fallbackRoute: RouteName.account,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          const SectionLabel(title: 'Assistance'),
          RuledGroup(
            children: [
              NavTile(
                icon: Icons.support_agent_rounded,
                title: 'Mes demandes d’assistance',
                subtitle: 'Ouvrir ou suivre une demande',
                onTap: () =>
                    Navigator.pushNamed<Object?>(context, RouteName.support),
              ),
              NavTile(
                icon: Icons.mail_outline_rounded,
                title: 'Écrire au support',
                subtitle: config.supportEmail,
                onTap: () => _open(context, 'mailto:${config.supportEmail}'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Informations légales'),
          RuledGroup(
            children: [
              NavTile(
                icon: Icons.description_outlined,
                title: 'Conditions d’utilisation',
                subtitle: 'Règles d’usage du service',
                onTap: () => _open(context, config.termsUrl),
              ),
              NavTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Politique de confidentialité',
                subtitle: 'Traitement de vos données',
                onTap: () => _open(context, config.privacyUrl),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Version ${config.appVersion}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, String address) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await context.read<UrlOpener>().open(Uri.parse(address));
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir ce lien.')),
      );
    }
  }
}
