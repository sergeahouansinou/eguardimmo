import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../viewmodels/new_staff_thread_viewmodel.dart';
import '../widgets/attachment_tray.dart';
import '../widgets/recipient_picker.dart';

/// Nouveau message de l'équipe à un locataire, à un propriétaire mandant ou
/// à un collègue.
class const NewStaffThreadScreen({super.key}) extends StatefulWidget {
  static const title = 'Nouveau message';

  @override
  State<NewStaffThreadScreen> createState() => _NewStaffThreadScreenState();
}

class _NewStaffThreadScreenState() extends State<NewStaffThreadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  List<PickedAttachment> _files = const [];

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit(NewStaffThreadViewModel viewModel) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final navigator = Navigator.of(context);
    await viewModel.submit(
      subject: _subject.text,
      body: _body.text,
      attachments: _files,
    );
    final createdId = viewModel.createdId;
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
    final viewModel = context.watch<NewStaffThreadViewModel>();
    return SubPageScaffold(
      title: NewStaffThreadScreen.title,
      fallbackRoute: RouteName.agencyMessages,
      footer: AppButton(
        label: 'Envoyer',
        expanded: true,
        loading: viewModel.submitting,
        onPressed: () => _submit(viewModel),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            const SectionLabel(title: 'Destinataire'),
            ChipRow(
              children: [
                for (final kind in viewModel.kinds)
                  AppChoiceChip(
                    label: kind.recipientLabel,
                    selected: viewModel.kind == kind,
                    onSelected: () => viewModel.selectKind(kind),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            RecipientPicker(viewModel: viewModel),
            const SizedBox(height: AppSpacing.section),
            AppTextField(
              label: 'Objet',
              placeholder: 'Ex. Quittance de novembre',
              controller: _subject,
              maxLength: NewStaffThreadViewModel.subjectMaxLength,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.required(value, message: 'Indiquez un objet'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Message',
              placeholder: 'Ex. Bonjour, voici votre quittance de novembre.',
              controller: _body,
              maxLines: 6,
              maxLength: NewStaffThreadViewModel.bodyMaxLength,
              keyboardType: TextInputType.multiline,
              validator: (value) =>
                  Validators.required(value, message: 'Écrivez votre message'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AttachmentTray(
              files: _files,
              enabled: !viewModel.submitting,
              onChanged: (files) => setState(() => _files = files),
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
