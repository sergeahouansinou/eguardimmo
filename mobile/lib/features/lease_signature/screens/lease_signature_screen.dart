import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/documents/document_viewer.dart';
import '../../../core/reauth/guarded_write.dart';
import '../../../core/state/load_state.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../../../core/widgets/skeleton.dart';
import '../../account/widgets/planche_session_gate.dart';
import '../models/lease_signature.dart';
import '../viewmodels/lease_signature_viewmodel.dart';
import '../widgets/refusal_sheet.dart';
import '../widgets/signature_agreement.dart';
import '../widgets/signature_dock.dart';
import '../widgets/signature_document.dart';
import '../widgets/signature_outcome.dart';
import '../widgets/signature_pad.dart';
import '../widgets/signature_summary.dart';

/// Maquette 36 : « Signer le document ». Le locataire lit le PDF figé, pose
/// sa signature, certifie son accord, puis signe (preuve d'identité récente
/// exigée) ou refuse avec un motif.
class const LeaseSignatureScreen({super.key}) extends StatelessWidget {
  static const title = 'Signer le document';

  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: title,
      signedOutMessage: 'Connectez-vous pour signer votre bail.',
      builder: (context, _) => const _SignatureView(),
    );
  }
}

class const _SignatureView() extends StatelessWidget {
  Future<void> _sign(BuildContext context) async {
    final viewModel = context.read<LeaseSignatureViewModel>();
    if (!viewModel.validate()) return;
    final outcome = await guardedWrite<LeaseSignature>(
      context,
      viewModel.sign,
      reauth: true,
    );
    if (!context.mounted) return;
    switch (outcome) {
      case GuardedDone():
        showPlancheToast(context, 'Bail signé');
      case GuardedRefused(:final message, :final status, :final code):
        showPlancheToast(context, message, warning: true);
        if (status == 409 && code != 'lease_signature_not_viewed') {
          await viewModel.load();
        }
      case GuardedCancelled():
        break;
    }
  }

  Future<void> _refuse(BuildContext context) {
    final viewModel = context.read<LeaseSignatureViewModel>();
    final outer = context;
    return showRefusalSheet(
      context,
      submit: (sheetContext, choice) async {
        final outcome = await guardedWrite<LeaseSignature>(
          sheetContext,
          () => viewModel.refuse(choice.reason, choice.note),
        );
        switch (outcome) {
          case GuardedDone():
            if (outer.mounted) {
              showPlancheToast(outer, 'Signature refusée', warning: true);
            }
            return null;
          case GuardedRefused(:final message, :final status):
            if (status == 409) await viewModel.load();
            return message;
          case GuardedCancelled():
            return 'Le refus n’a pas été enregistré.';
        }
      },
    );
  }

  Future<void> _viewCopy(BuildContext context, LeaseSignature signature) {
    final viewModel = context.read<LeaseSignatureViewModel>();
    return showDocumentViewer(
      context,
      title: signature.document.name,
      load: viewModel.openDocument,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseSignatureViewModel>();
    final signature = viewModel.signature;
    final state = viewModel.state;
    if (state.dataOrNull == null) {
      return PlancheScaffold(
        title: LeaseSignatureScreen.title,
        body: PlancheLoadBody<SignatureDesk>(
          state: state,
          onRetry: viewModel.load,
          builder: (_, _) => const SizedBox.shrink(),
          emptyBuilder: (_) => const SizedBox.shrink(),
          skeleton: SkeletonKind.detail,
        ),
      );
    }
    if (signature == null) {
      return const PlancheScaffold(
        title: LeaseSignatureScreen.title,
        body: Center(
          child: PlancheEmpty(
            title: 'Aucun document à signer',
            message: 'Quand votre agence vous enverra un bail à signer, il apparaîtra ici.',
            icon: PlancheIcons.signature,
          ),
        ),
      );
    }
    if (!signature.isOpen) {
      return PlancheScaffold(
        title: LeaseSignatureScreen.title,
        body: SignatureOutcome(
          signature: signature,
          onViewCopy: () => _viewCopy(context, signature),
          onClose: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    return PlancheScaffold(
      title: LeaseSignatureScreen.title,
      body: _SignatureForm(signature: signature),
      dock: signatureDock(
        busy: viewModel.submitting,
        onSign: viewModel.documentRead ? () => _sign(context) : null,
        onLater: () => Navigator.of(context).maybePop(),
        onRefuse: () => _refuse(context),
      ),
    );
  }
}

class const _SignatureForm({required final LeaseSignature signature})
    extends StatelessWidget {
  static const _gutter = EdgeInsets.symmetric(horizontal: PlancheLayout.gutter);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseSignatureViewModel>();
    final error = viewModel.formError;
    final failure = switch (viewModel.state) {
      Failed<SignatureDesk>(:final message) => message,
      _ => null,
    };
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          PlancheLayout.screenInset,
          4,
          PlancheLayout.screenInset,
          PlancheScaffold.bottomSpace(context, hasDock: true),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PlancheLayout.gap,
          children: [
            if (failure != null)
              Padding(
                padding: _gutter,
                child: PlancheNote(
                  text: failure,
                  icon: PlancheIcons.exclamationmarkCircle,
                  tone: PlancheTone.danger,
                ),
              ),
            Padding(
              padding: _gutter,
              child: SignatureTitleCard(facts: signature.facts),
            ),
            Padding(
              padding: _gutter,
              child: SignatureFactsCard(facts: signature.facts),
            ),
            SignatureDocumentFrame(
              signature: signature,
              document: viewModel.document,
              onRetry: viewModel.reloadDocument,
            ),
            Padding(
              padding: _gutter,
              child: PlancheSectionHeader(
                title: 'Votre signature',
                action: PlancheTextButton(
                  label: 'Effacer',
                  small: true,
                  tone: PlancheTextTone.danger,
                  onPressed: viewModel.padSigned
                      ? viewModel.clearSignature
                      : null,
                ),
              ),
            ),
            Padding(
              padding: _gutter,
              child: SignaturePad(
                signed: viewModel.padSigned,
                name: signature.signerName,
                dateLabel: Formatters.dateLong(DateTime.now()),
                onTap: viewModel.placeSignature,
              ),
            ),
            Padding(
              padding: _gutter,
              child: SignatureAgreement(
                agreed: viewModel.agreed,
                onToggle: viewModel.toggleAgreement,
              ),
            ),
            if (error != null)
              Padding(
                padding: _gutter,
                child: Semantics(
                  liveRegion: true,
                  child: Text(error, style: PlancheText.error),
                ),
              ),
            Padding(
              padding: _gutter,
              child: PlancheNote(
                text:
                    'Signature sécurisée eGuardImmo. Ce lien est valable jusqu’au ${Formatters.dateLong(signature.expiresAt.toLocal())}.',
                icon: PlancheIcons.lockFill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
