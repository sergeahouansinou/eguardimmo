import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../models/pro_application.dart';
import '../models/pro_enums.dart';
import '../services/pro_application_service.dart';
import '../viewmodels/pro_wizard_viewmodel.dart';
import '../widgets/wizard/agency_step.dart';
import '../widgets/wizard/contact_step.dart';
import '../widgets/wizard/document_picking.dart';
import '../widgets/wizard/identity_step.dart';
import '../widgets/wizard/reinforce_step.dart';
import '../widgets/wizard/review_step.dart';
import '../widgets/wizard/sent_view.dart';
import '../widgets/wizard/wizard_controllers.dart';
import '../widgets/wizard/wizard_header.dart';

/// Maquette 57 : l'assistant « Devenir Pro » en cinq étapes. `correcting`
/// reprend une demande rejetée pour la corriger et la renvoyer.
class const ProWizardScreen({super.key, final ProApplication? correcting})
    extends StatelessWidget {
  static const title = 'Devenir Pro';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour devenir Pro.',
      builder: (context, user) => ChangeNotifierProvider(
        create: (context) => ProWizardViewModel(
          context.read<ProApplicationService>(),
          correcting: correcting,
          accountName: user.name,
        ),
        child: const _WizardView(),
      ),
    );
  }
}

class const _WizardView() extends StatefulWidget {
  @override
  State<_WizardView> createState() => _WizardViewState();
}

class _WizardViewState() extends State<_WizardView> {
  static const _heads = [
    (
      'Vérifions votre identité',
      'Deux petits documents pour gagner la confiance des utilisateurs.',
    ),
    (
      'Parlons de votre agence',
      'Ces informations créent votre espace professionnel.',
    ),
    ('Où vous joindre ?', 'Identité légale et coordonnées de l’agence.'),
    (
      'Renforcez votre dossier',
      'Le logo est obligatoire. Le reste est facultatif.',
    ),
    (
      'Tout est prêt ?',
      'Vérifiez votre dossier puis envoyez-le à notre équipe.',
    ),
  ];

  late final WizardControllers _controllers = WizardControllers(
    context.read<ProWizardViewModel>().draft,
  );
  final ScrollController _scroll = ScrollController();
  int _shownStep = 0;

  @override
  void dispose() {
    _controllers.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pick(ProDocument document) async {
    final viewModel = context.read<ProWizardViewModel>();
    if (viewModel.draft.files.containsKey(document)) {
      viewModel.detach(document);
      return;
    }
    final file = await pickProDocument(context, document);
    if (file != null && mounted) viewModel.attach(document, file);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProWizardViewModel>();
    if (viewModel.step != _shownStep) {
      _shownStep = viewModel.step;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
    }
    if (viewModel.sent) {
      return PlancheScaffold(
        title: ProWizardScreen.title,
        children: [
          SentView(
            onFollow: () =>
                RouterManager.go(Navigator.of(context), RouteName.proRequest),
          ),
        ],
      );
    }
    final (title, subtitle) = _heads[viewModel.step];
    final failure = viewModel.failure;
    return PlancheScaffold(
      title: ProWizardScreen.title,
      controller: _scroll,
      dock: PlancheDock(
        leading: [
          if (viewModel.step > 0)
            PlancheGhostButton(
              label: 'Retour',
              onPressed: viewModel.sending ? null : viewModel.back,
            ),
        ],
        primary: PlancheButton(
          label: viewModel.isLast ? 'Envoyer ma demande' : 'Continuer',
          loading: viewModel.sending,
          onPressed: viewModel.next,
        ),
      ),
      children: [
        WizardHeader(
          step: viewModel.step + 1,
          total: ProWizardViewModel.steps,
          title: title,
          subtitle: subtitle,
        ),
        if (failure != null)
          PlancheNote(
            text: failure,
            icon: PlancheIcons.exclamationmarkTriangleFill,
            tone: PlancheTone.danger,
          ),
        switch (viewModel.step) {
          0 => IdentityStep(
            viewModel: viewModel,
            controllers: _controllers,
            onPick: _pick,
          ),
          1 => AgencyStep(viewModel: viewModel, controllers: _controllers),
          2 => ContactStep(viewModel: viewModel, controllers: _controllers),
          3 => ReinforceStep(
            viewModel: viewModel,
            controllers: _controllers,
            onPick: _pick,
          ),
          _ => ReviewStep(viewModel: viewModel),
        },
      ],
    );
  }
}
