import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/url_opener.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/auth_language.dart';
import '../../auth/viewmodels/auth_preferences_viewmodel.dart';
import '../models/appearance_mode.dart';
import '../viewmodels/appearance_viewmodel.dart';
import '../widgets/country_flag.dart';
import '../widgets/settings/appearance_sheet.dart';
import '../widgets/settings/language_sheet.dart';

/// Maquette 42 : « Paramètres ».
class const SettingsScreen({
  super.key,
  final AppConfig config = AppConfig.current,
}) extends StatelessWidget {
  void _open(BuildContext context, String route) =>
      Navigator.of(context).pushNamed<Object?>(route);

  Future<void> _pickAppearance(BuildContext context) async {
    final viewModel = context.read<AppearanceViewModel>();
    final mode = await showAppearanceSheet(context, current: viewModel.mode);
    if (mode == null || !context.mounted) return;
    final saved = await viewModel.select(mode);
    if (!context.mounted) return;
    showPlancheToast(
      context,
      saved
          ? 'Apparence enregistrée'
          : 'Ce choix n’a pas pu être enregistré sur l’appareil.',
      warning: !saved,
    );
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final preferences = context.read<AuthPreferencesViewModel>();
    final language = await showLanguageSheet(
      context,
      current: preferences.language,
    );
    if (language == null || !context.mounted) return;
    await preferences.selectLanguage(language);
    if (!context.mounted) return;
    final failure = preferences.error;
    showPlancheToast(
      context,
      failure ??
          switch (language) {
            AuthLanguage.fr => 'Langue : français',
            AuthLanguage.en => 'Language: English',
          },
      warning: failure != null,
    );
  }

  Future<void> _openStore(BuildContext context, String thanks) async {
    final opened = await context.read<UrlOpener>().open(
      Uri.parse(config.storeUrl),
    );
    if (!context.mounted) return;
    showPlancheToast(
      context,
      opened ? thanks : 'La page de l’application n’a pas pu être ouverte.',
      warning: !opened,
    );
  }

  Future<void> _share(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: config.storeUrl));
    } on PlatformException {
      if (context.mounted) {
        showPlancheToast(
          context,
          'Le lien n’a pas pu être copié.',
          warning: true,
        );
      }
      return;
    }
    if (!context.mounted) return;
    showPlancheToast(context, 'Lien de l’application copié');
  }

  @override
  Widget build(BuildContext context) {
    final country = context.watch<AuthPreferencesViewModel>().country;
    final language = context.watch<AuthPreferencesViewModel>().language;
    final AppearanceMode mode = context.watch<AppearanceViewModel>().mode;
    return PlancheScaffold(
      title: 'Paramètres',
      children: [
        const PlancheSectionHeader(title: 'Pays'),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Pays',
              subtitle: country.name,
              icon: PlancheIcons.flag,
              onTap: () => _open(context, RouteName.accountCountry),
            ),
          ],
        ),
        const PlancheSectionHeader(title: 'Général'),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Préférences',
              subtitle: mode.summary,
              icon: PlancheIcons.moonStars,
              onTap: () => _pickAppearance(context),
            ),
            PlancheRow(
              title: 'Langue',
              subtitle: language.nativeName,
              icon: PlancheIcons.globe,
              trailing: CountryFlag(code: language.flagCode, small: true),
              showChevron: true,
              onTap: () => _pickLanguage(context),
            ),
            PlancheRow(
              title: 'Notifications',
              subtitle: 'E-mail et notifications push',
              icon: PlancheIcons.bell,
              onTap: () => _open(context, RouteName.accountNotificationPrefs),
            ),
            PlancheRow(
              title: 'Mettre à jour',
              subtitle: 'v${config.appVersion}',
              icon: PlancheIcons.arrow2Circlepath,
              onTap: () => _openStore(context, 'Page de l’application ouverte'),
            ),
            PlancheRow(
              title: 'Vos avis comptent',
              icon: PlancheIcons.heart,
              onTap: () => _openStore(context, 'Page de l’application ouverte'),
            ),
          ],
        ),
        const PlancheSectionHeader(title: 'Confidentialité et sécurité'),
        PlancheList(
          children: [
            PlancheRow(
              title: 'Sécurité du compte',
              subtitle: 'Mot de passe, double authentification, appareils',
              icon: PlancheIcons.lockShield,
              onTap: () => _open(context, RouteName.accountSecurity),
            ),
            PlancheRow(
              title: 'Politique de confidentialité',
              subtitle: 'Consentements et export des données',
              icon: PlancheIcons.shield,
              onTap: () => _open(context, RouteName.accountPrivacy),
            ),
            PlancheRow(
              title: 'Partager l’application',
              icon: PlancheIcons.share,
              onTap: () => _share(context),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
          child: Text(
            'eGuardImmo v${config.appVersion}',
            textAlign: TextAlign.center,
            style: PlancheText.t3,
          ),
        ),
      ],
    );
  }
}
