import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../models/review.dart';
import '../../services/marketplace_service.dart';
import '../../viewmodels/review_form_viewmodel.dart';
import '../detail/detail_style.dart';
import '../home/home_style.dart';

/// Feuille « Laisser un avis » : renvoie l'avis déposé, ou `null` si le
/// voyageur renonce.
Future<ListingReview?> showReviewSheet(
  BuildContext context, {
  required String listingRef,
  required String listingTitle,
}) {
  final service = context.read<MarketplaceService>();
  return showAppSheet<ListingReview>(
    context,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => ReviewFormViewModel(service, listingRef),
      child: ReviewSheet(listingTitle: listingTitle),
    ),
  );
}

class const ReviewSheet({super.key, required final String listingTitle})
    extends StatefulWidget {
  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState() extends State<ReviewSheet> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit(ReviewFormViewModel form) async {
    await form.submit(_comment.text);
    final sent = form.sent;
    if (sent != null && mounted) Navigator.of(context).pop(sent);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<ReviewFormViewModel>();
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Laisser un avis', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.listingTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Votre note *', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var stars = 1; stars <= 5; stars++)
              _StarButton(
                stars: stars,
                filled: stars <= form.rating,
                selected: stars == form.rating,
                onTap: () => form.rate(stars),
              ),
          ],
        ),
        SizedBox(
          height: 20,
          child: Text(
            form.ratingLabel,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        if (form.missingRating)
          Text(
            'Choisissez une note de 1 à 5.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: HomeColors.error),
          ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Commentaire (facultatif)',
          placeholder: 'ex. Logement conforme aux photos, hôte réactif.',
          controller: _comment,
          maxLines: 4,
          maxLength: ReviewFormViewModel.commentMaxLength,
          keyboardType: TextInputType.multiline,
        ),
        if (form.error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: form.error!),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: AppButton(
                label: 'Annuler',
                style: AppButtonStyle.outline,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Envoyer',
                loading: form.busy,
                onPressed: () => _submit(form),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const _StarButton({
  required final int stars,
  required final bool filled,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$stars sur 5',
      child: Semantics(
        button: true,
        selected: selected,
        label: '$stars sur 5',
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: SizedBox.square(
            dimension: 48,
            child: Icon(
              filled ? ReviewIcons.star : ReviewIcons.starEmpty,
              size: 30,
              color: HomeColors.accent,
            ),
          ),
        ),
      ),
    );
  }
}
