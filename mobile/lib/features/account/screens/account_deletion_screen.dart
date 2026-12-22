import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../models/security_overview.dart';
import '../services/account_service.dart';
import '../viewmodels/deletion_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/proof/account_proof.dart';
import '../widgets/security/check_row.dart';

/// Maquette 48 : « Supprimer mon compte ».
class const AccountDeletionScreen({super.key}) extends StatefulWidget {
  @override
  State<AccountDeletionScreen> createState() => _AccountDeletionScreenState();
}

class _AccountDeletionScreenState() extends State<AccountDeletionScreen> {
  static const confirmWord = 'SUPPRIMER';

  final _password = TextEditingController();
  final _word = TextEditingController();
  bool _understood = false;
  bool _tried = false;
  bool _busy = false;
  bool _done = false;
  String? _serverError;

  @override
  void dispose() {
    _password.dispose();
    _word.dispose();
    super.dispose();
  }

  Future<void> _delete({required bool twoFactor}) async {
    if (_busy) return;
    setState(() {
      _tried = true;
      _serverError = null;
    });
    final valid =
        (twoFactor || _password.text.isNotEmpty) &&
        _word.text.trim() == confirmWord &&
        _understood;
    if (!valid) return;
    final service = context.read<AccountService>();
    final session = context.read<SessionViewModel>();
    setState(() => _busy = true);
    final outcome = await AccountProof(service)
        .runFresh<bool>(context, () async {
          await service.deleteAccount();
          return true;
        }, password: twoFactor ? null : _password.text);
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        _password.clear();
        _word.clear();
        setState(() {
          _busy = false;
          _done = true;
        });
        showPlancheToast(context, 'Votre compte a été supprimé');
        await session.signOut();
      case GuardedRefused(:final message, :final fieldErrors):
        setState(() {
          _busy = false;
          _serverError = fieldErrors[AccountProof.passwordKey]?.firstOrNull;
        });
        if (_serverError == null) {
          showPlancheToast(context, message, warning: true);
        }
      case GuardedCancelled():
        setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return const _DoneView();
    return PlancheSessionGate(
      title: 'Supprimer mon compte',
      signedOutMessage: 'Connectez-vous pour supprimer votre compte.',
      builder: (context, _) {
        final viewModel = context.watch<DeletionViewModel>();
        return PlancheScaffold(
          title: 'Supprimer mon compte',
          body: PlancheLoadBody<SecurityOverview>(
            state: viewModel.state,
            onRetry: viewModel.load,
            emptyBuilder: (_) => const SizedBox.shrink(),
            builder: (context, overview) => AccountScroll(
              children: _blocks(context, twoFactor: overview.twoFactor.enabled),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _blocks(BuildContext context, {required bool twoFactor}) {
    final passwordError = _tried && _password.text.isEmpty
        ? 'Saisissez votre mot de passe pour confirmer.'
        : _serverError;
    final wordError = _tried && _word.text.trim() != confirmWord
        ? 'Tapez le mot SUPPRIMER en majuscules.'
        : null;
    return [
      const _Consequences(),
      Align(
        alignment: Alignment.centerLeft,
        child: PlancheTextButton(
          label: 'Exporter mes données avant de partir',
          icon: PlancheIcons.arrowDownDoc,
          iconFirst: true,
          onPressed: () =>
              Navigator.of(context)
                  .pushNamed<Object?>(RouteName.accountPrivacy),
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          PlancheFieldGroup(
            children: [
              if (!twoFactor)
                PlancheField(
                  label: 'Mot de passe',
                  placeholder: 'Votre mot de passe',
                  controller: _password,
                  isRequired: true,
                  obscure: true,
                  error: passwordError,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _serverError = null),
                ),
              PlancheField(
                label: 'Tapez $confirmWord pour confirmer',
                placeholder: confirmWord,
                controller: _word,
                isRequired: true,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                error: wordError,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          CheckRow(
            value: _understood,
            onChanged: (value) => setState(() => _understood = value),
            label: 'Je comprends que mon compte ne pourra pas être récupéré.',
          ),
          if (_tried && !_understood)
            const Text(
              'Cochez la case pour continuer.',
              style: PlancheText.error,
            ),
          PlancheButton(
            label: 'Supprimer définitivement',
            icon: PlancheIcons.trash,
            tone: PlancheButtonTone.destructive,
            loading: _busy,
            expanded: true,
            onPressed: () => _delete(twoFactor: twoFactor),
          ),
          Center(
            child: PlancheTextButton(
              label: 'Annuler',
              tone: PlancheTextTone.neutral,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    ];
  }
}

class const _Consequences() extends StatelessWidget {
  static const _effects = [
    (
      PlancheIcons.personCropCircleBadgeXmark,
      'Votre compte est fermé et vos appareils connectés sont déconnectés.',
    ),
    (
      PlancheIcons.envelope,
      'Votre adresse e-mail est libérée : vous pourrez vous réinscrire plus tard.',
    ),
    (
      PlancheIcons.docText,
      'Les quittances et factures déjà émises restent conservées par les agences pendant la durée légale.',
    ),
    (
      PlancheIcons.building2Fill,
      'Si vous gérez une agence, transférez-en la propriété avant de continuer.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 12,
            children: [
              const PlancheIconTile(
                icon: PlancheIcons.exclamationmarkTriangleFill,
                tone: PlancheTone.danger,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: const Text(
                    'Cette action est irréversible',
                    style: PlancheText.h,
                  ),
                ),
              ),
            ],
          ),
          for (final (icon, text) in _effects)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                ExcludeSemantics(
                  child: Icon(icon, size: 18, color: PlancheColors.muted),
                ),
                Expanded(
                  child: Text(
                    text,
                    style: PlancheText.t2.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                      color: PlancheColors.text2,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class const _DoneView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheScaffold(
      title: 'Supprimer mon compte',
      body: AccountScroll(
        children: [
          const SizedBox(height: 40),
          const PlancheEmpty(
            icon: PlancheIcons.checkmarkCircle,
            title: 'Compte supprimé',
            message:
                'Vos accès ont été révoqués. Merci d’avoir utilisé eGuardImmo.',
          ),
          Center(
            child: PlancheButton(
              label: 'Retour à l’accueil',
              onPressed: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil<Object?>(
                    RouteName.explore,
                    (_) => false,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
