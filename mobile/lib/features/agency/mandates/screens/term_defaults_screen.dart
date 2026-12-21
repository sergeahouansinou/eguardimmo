import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/mandate_term_defaults.dart';
import '../viewmodels/mandates_list_viewmodel.dart';
import '../viewmodels/term_defaults_viewmodel.dart';
import '../widgets/terms_form.dart';

class const TermDefaultsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TermDefaultsViewModel>();
    final rights = context.watch<MandatesAccessViewModel>().state.dataOrNull;
    return SubPageScaffold(
      title: 'Honoraires par défaut',
      fallbackRoute: RouteName.agencyMandatesHome,
      body: AsyncBody<TermDefaultsState>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, state) => _DefaultsForm(
          key: ValueKey(state.defaults?.lockVersion),
          state: state,
          viewModel: viewModel,
          canWrite: rights?.defaults ?? false,
        ),
      ),
    );
  }
}

class const _DefaultsForm({
  super.key,
  required final TermDefaultsState state,
  required final TermDefaultsViewModel viewModel,
  required final bool canWrite,
}) extends StatefulWidget {
  @override
  State<_DefaultsForm> createState() => _DefaultsFormState();
}

class _DefaultsFormState() extends State<_DefaultsForm> {
  late final TermsFormController _terms = switch (widget.state.defaults) {
    final defaults? => TermsFormController.fromDefaults(defaults),
    null => TermsFormController(currency: widget.state.currency),
  };
  String? _message;
  String? _success;

  @override
  void dispose() {
    _terms.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final input = _terms.validate();
    if (input == null) {
      setState(() {
        _message = 'Corrigez les champs signalés.';
        _success = null;
      });
      return;
    }
    final result = await widget.viewModel.save(input);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        setState(() {
          _message = null;
          _success = 'Honoraires par défaut enregistrés.';
        });
      case WriteRefused(:final message, :final fieldErrors):
        _terms.showServerErrors(fieldErrors);
        setState(() {
          _success = null;
          _message = fieldErrors.isEmpty
              ? message
              : 'Corrigez les champs signalés.';
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.viewModel.busy;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            InlineMessage(
              tone: PillTone.info,
              message: widget.state.defaults == null
                  ? 'Votre agence n’a pas encore défini d’honoraires par défaut. Ils préremplissent chaque nouveau mandat.'
                  : 'Ces conditions préremplissent chaque nouveau mandat (montants en ${widget.state.currency}). Les mandats existants ne changent pas.',
            ),
            if (!widget.canWrite)
              const InlineMessage(
                tone: PillTone.info,
                message: 'Lecture seule : seuls le titulaire et les administrateurs modifient ces honoraires.',
              ),
            if (_message case final message?) InlineMessage(message: message),
            if (_success case final success?)
              InlineMessage(tone: PillTone.success, message: success),
            AbsorbPointer(
              absorbing: !widget.canWrite,
              child: TermsFormFields(controller: _terms),
            ),
            if (widget.canWrite)
              AppButton(
                label: 'Enregistrer',
                expanded: true,
                loading: busy,
                onPressed: busy ? null : _save,
              ),
          ],
        ),
      ],
    );
  }
}
