import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/app_config.dart';
import '../../models/listing.dart';
import 'home_toast.dart';

/// Copie le lien public de l'annonce et le confirme par un message bref.
Future<void> copyListingLink(
  BuildContext context,
  ListingSummary listing,
) async {
  final base = AppConfig.current.sebookUrl.replaceAll(RegExp(r'/+$'), '');
  await Clipboard.setData(ClipboardData(text: '$base/listings/${listing.ref}'));
  if (!context.mounted) return;
  showHomeToast(context, 'Lien de l’annonce copié');
}
