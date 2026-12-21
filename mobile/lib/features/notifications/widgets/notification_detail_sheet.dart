import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../models/app_notification.dart';

Future<void> showNotificationDetail(
  BuildContext context,
  AppNotification notification,
) => showAppSheet<void>(
  context,
  builder: (sheetContext) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        notification.title,
        style: Theme.of(sheetContext).textTheme.titleLarge,
      ),
      if (notification.detail case final detail?) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(detail, style: Theme.of(sheetContext).textTheme.bodyLarge),
      ],
      const SizedBox(height: AppSpacing.sm),
      Text(
        Formatters.dateTime(notification.createdAt),
        style: Theme.of(sheetContext).textTheme.bodySmall
            ?.copyWith(color: sheetContext.palette.textMuted),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppButton(
        label: 'Fermer',
        style: AppButtonStyle.outline,
        onPressed: () => Navigator.pop(sheetContext),
      ),
    ],
  ),
);
