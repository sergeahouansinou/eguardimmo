import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/phone_launcher.dart';
import '../../../../../core/services/url_opener.dart';
import '../../../../../core/widgets/app_button.dart';
import 'detail_widgets.dart';

/// Appeler, écrire un SMS ou un e-mail : seuls les schémas `tel`, `sms` et
/// `mailto` sont ouverts, après normalisation du numéro.
class const ContactButtons({
  super.key,
  final String? phone,
  final String? email,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (phone == null && email == null) return const SizedBox.shrink();
    final opener = context.read<UrlOpener>();
    final messenger = ScaffoldMessenger.of(context);
    Future<void> run(Future<bool> Function() open, String failure) async {
      if (!await open()) {
        messenger.showSnackBar(SnackBar(content: Text(failure)));
      }
    }

    Future<void> dial(Future<bool> Function(String number) open) async {
      final number = phone!;
      if (PhoneLauncher.normalize(number) == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Numéro invalide')),
        );
        return;
      }
      await run(
        () => open(number),
        'Impossible d’ouvrir l’application du téléphone.',
      );
    }

    return RowActions(
      children: [
        if (phone != null) ...[
          AppButton(
            label: 'Appeler',
            style: AppButtonStyle.ghost,
            onPressed: () => dial(const PhoneLauncher().call),
          ),
          AppButton(
            label: 'Écrire',
            style: AppButtonStyle.ghost,
            onPressed: () => dial(const PhoneLauncher().message),
          ),
        ],
        if (email != null)
          AppButton(
            label: 'E-mail',
            style: AppButtonStyle.ghost,
            onPressed: () => run(
              () => opener.open(Uri(scheme: 'mailto', path: email)),
              'Impossible d’ouvrir l’application de messagerie.',
            ),
          ),
      ],
    );
  }
}
