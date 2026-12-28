import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/date_wheel.dart';
import '../../../core/widgets/inline_message.dart';
import '../services/marketplace_service.dart';
import '../viewmodels/visit_request_viewmodel.dart';

Future<void> showVisitSheet(
  BuildContext context, {
  required String listingRef,
}) {
  final service = context.read<MarketplaceService>();
  return showAppSheet<void>(
    context,
    pinnedHeader: true,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => VisitRequestViewModel(service, listingRef),
      child: const VisitSheet(),
    ),
  );
}

class const VisitSheet({super.key}) extends StatefulWidget {
  @override
  State<VisitSheet> createState() => _VisitSheetState();
}

class _VisitSheetState() extends State<VisitSheet> {
  DateTime? _day;
  TimeOfDay? _time;
  bool _missingDay = false;
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit(VisitRequestViewModel viewModel) async {
    if (_day == null) {
      setState(() => _missingDay = true);
      return;
    }
    await viewModel.submit(slot: _slotText(_day!), message: _message.text);
  }

  String _slotText(DateTime day) {
    final date = _dayText(day);
    final time = _time;
    return time == null ? date : '$date à ${_timeText(time)}';
  }

  static String _dayText(DateTime day) =>
      DateFormat('EEEE d MMMM y', Formatters.locale).format(day);

  static String _timeText(TimeOfDay time) =>
      '${time.hour} h ${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDay() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showWheelDate(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDate: _day ?? today.add(const Duration(days: 1)),
      helpText: 'Jour de la visite',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _day = picked;
      _missingDay = false;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showWheelTime(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Heure souhaitée',
    );
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<VisitRequestViewModel>();
    final theme = Theme.of(context);
    if (viewModel.sent) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Demande envoyée', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Votre demande est transmise à l’agence. Elle vous répondra dès que possible.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Fermer',
            expanded: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }
    return PinnedSheetBody(
      header: [
        Semantics(
          header: true,
          child: Text('Demander une visite', style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      footer: [
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Envoyer la demande',
          expanded: true,
          loading: viewModel.busy,
          onPressed: () => _submit(viewModel),
        ),
      ],
      children: [
        Text('Créneau souhaité', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              flex: 3,
              child: AppButton(
                label: _day == null ? 'Choisir le jour' : _dayText(_day!),
                style: AppButtonStyle.outline,
                expanded: true,
                onPressed: _pickDay,
              ),
            ),
            Expanded(
              flex: 2,
              child: AppButton(
                label: _time == null ? 'Heure' : _timeText(_time!),
                style: AppButtonStyle.outline,
                expanded: true,
                onPressed: _pickTime,
              ),
            ),
          ],
        ),
        if (_missingDay) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Indiquez un créneau',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.danger,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Message',
          placeholder: 'ex. Nous sommes deux, arrivée en train.',
          controller: _message,
          maxLines: 3,
          maxLength: VisitRequestViewModel.messageMaxLength,
          keyboardType: TextInputType.multiline,
        ),
        if (viewModel.error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: viewModel.error!),
        ],
      ],
    );
  }
}
