import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/app_config.dart';
import '../../models/listing.dart';
import 'home_style.dart';

/// Copie le lien public de l'annonce et le confirme par un message bref.
Future<void> copyListingLink(
  BuildContext context,
  ListingSummary listing,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final base = AppConfig.current.sebookUrl.replaceAll(RegExp(r'/+$'), '');
  await Clipboard.setData(ClipboardData(text: '$base/listings/${listing.ref}'));
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1800),
        backgroundColor: HomeColors.text,
        elevation: 8,
        margin: const EdgeInsets.fromLTRB(26, 0, 26, 92),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Row(
          spacing: 8,
          children: [
            Icon(HomeIcons.toastCheck, size: 20, color: HomeColors.white),
            Expanded(
              child: Text(
                'Lien de l’annonce copié',
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w500,
                  color: HomeColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
