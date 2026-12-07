import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../messages_copy.dart';
import '../models/compose_option.dart';
import '../viewmodels/new_thread_viewmodel.dart';

/// Message à l'agence ; [leaseId] présélectionne le bail d'où l'on vient.
class const NewThreadScreen({super.key, final String? leaseId})
    extends StatelessWidget {
  static const title = 'Écrire à l’agence';

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewThreadViewModel>();
    final options = viewModel.state.dataOrNull;
    if (options != null && options.isNotEmpty) {
      return _Form(viewModel: viewModel, options: options, leaseId: leaseId);
    }
    return SubPageScaffold(
      title: title,
      fallbackRoute: RouteName.messages,
      body: AsyncBody<List<ComposeOption>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (options) => options.isEmpty,
        emptyTitle: 'Aucun bail ne permet d’écrire pour le moment',
        emptyMessage: 'Vous pouvez écrire à l’agence tant qu’un de vos baux est visible dans votre espace.',
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class const _Form({
  required final NewThreadViewModel viewModel,
  required final List<ComposeOption> options,
  final String? leaseId,
}) extends StatefulWidget {
  @override
  State<_Form> createState() => _FormState();
}

class _FormState() extends State<_Form> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  late ComposeOption _option = widget.options.firstWhere(
    (option) => option.leaseId == widget.leaseId,
    orElse: () => widget.options.first,
  );

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final navigator = Navigator.of(context);
    await widget.viewModel.submit(
      option: _option,
      subject: _subject.text,
      body: _body.text,
    );
    final createdId = widget.viewModel.createdId;
    if (createdId != null && mounted) {
      unawaited(
        navigator.pushReplacementNamed<Object?, Object?>(
          RouteName.conversation,
          arguments: ResourceArgs(createdId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModel = widget.viewModel;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return SubPageScaffold(
      title: NewThreadScreen.title,
      fallbackRoute: RouteName.messages,
      footer: AppButton(
        label: 'Envoyer',
        expanded: true,
        loading: viewModel.submitting,
        onPressed: _submit,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (widget.options.length == 1)
              RuledColumn(
                children: [
                  KeyValueRow(
                    label: 'À',
                    value: _option.agencyName ?? 'Votre agence',
                  ),
                  KeyValueRow(
                    label: 'Bail',
                    value: _option.leaseReference ?? 'Votre bail',
                  ),
                ],
              )
            else ...[
              const SectionLabel(title: 'Bail concerné'),
              DropdownButtonFormField<ComposeOption>(
                initialValue: _option,
                isExpanded: true,
                decoration: const InputDecoration(hintText: 'Choisir un bail'),
                items: [
                  for (final option in widget.options)
                    DropdownMenuItem(
                      value: option,
                      child: Text(
                        option.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _option = value);
                },
              ),
            ],
            const SizedBox(height: AppSpacing.section),
            AppTextField(
              label: 'Objet',
              placeholder: 'Ex. Question sur ma quittance de novembre',
              controller: _subject,
              maxLength: NewThreadViewModel.subjectMaxLength,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.required(value, message: 'Indiquez un objet'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Message',
              placeholder: 'Ex. Bonjour, je n’ai pas reçu ma quittance.',
              controller: _body,
              maxLines: 6,
              maxLength: NewThreadViewModel.bodyMaxLength,
              keyboardType: TextInputType.multiline,
              validator: (value) =>
                  Validators.required(value, message: 'Écrivez votre message'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$notANoticeText Le message reste dans votre historique.',
              style: muted,
            ),
            if (viewModel.error case final message?) ...[
              const SizedBox(height: AppSpacing.md),
              InlineMessage(message: message),
            ],
          ],
        ),
      ),
    );
  }
}
