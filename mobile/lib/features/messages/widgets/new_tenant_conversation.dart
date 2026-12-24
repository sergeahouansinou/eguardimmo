import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/load_state.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/compose_option.dart';
import '../models/messaging_scope.dart';
import '../services/threads_service.dart';
import '../viewmodels/new_thread_viewmodel.dart';
import 'new_conversation_body.dart';

/// Nouvelle conversation du locataire : le destinataire est l'agence du bail
/// choisi.
class const NewTenantConversation({
  super.key,
  required final MessagingScope scope,
  required final ValueChanged<String> onCreated,
  required final VoidCallback onCancel,
  final String? leaseId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => NewThreadViewModel(
        context.read<ThreadsService>(),
        ThreadsEndpoint(scope),
      )..load(),
      child: _Form(leaseId: leaseId, onCreated: onCreated, onCancel: onCancel),
    );
  }
}

class const _Form({
  required final ValueChanged<String> onCreated,
  required final VoidCallback onCancel,
  final String? leaseId,
}) extends StatefulWidget {
  @override
  State<_Form> createState() => _FormState();
}

class _FormState() extends State<_Form> {
  ComposeOption? _chosen;

  ComposeOption _option(List<ComposeOption> options) {
    final chosen = _chosen;
    if (chosen != null && options.contains(chosen)) return chosen;
    return options.firstWhere(
      (option) => option.leaseId == widget.leaseId,
      orElse: () => options.first,
    );
  }

  Future<void> _start(
    NewThreadViewModel viewModel,
    ComposeOption option,
    String subject,
    String body,
  ) async {
    await viewModel.submit(option: option, subject: subject, body: body);
    final id = viewModel.createdId;
    if (id != null && mounted) widget.onCreated(id);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewThreadViewModel>();
    final options = viewModel.state.dataOrNull;
    if (options == null) {
      return PlancheSheetPanel(
        children: [
          if (viewModel.state case Failed<List<ComposeOption>>(:final message))
            PlancheErrorState(message: message, onRetry: viewModel.load)
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      );
    }
    if (options.isEmpty) {
      return const PlancheSheetPanel(
        children: [
          PlancheEmpty(
            title: 'Aucun bail ne permet d’écrire',
            message: 'Vous pouvez écrire à l’agence tant qu’un de vos baux est visible dans votre espace.',
          ),
        ],
      );
    }
    final option = _option(options);
    return NewConversationBody(
      submitting: viewModel.submitting,
      error: viewModel.error,
      showNotice: true,
      onCancel: widget.onCancel,
      onStart: (subject, body) => _start(viewModel, option, subject, body),
      recipient: options.length == 1
          ? PlancheList(
              children: [
                PlancheRow(
                  title: option.agencyName ?? 'Votre agence',
                  subtitle: option.leaseReference == null
                      ? null
                      : 'Bail ${option.leaseReference}',
                  leading: PlancheAvatar(
                    initials: PlancheAvatar.initialsOf(
                      option.agencyName ?? 'Agence',
                    ),
                    size: PlancheAvatarSize.small,
                  ),
                ),
              ],
            )
          : PlancheList(
              children: [
                for (final entry in options)
                  PlancheRow(
                    title: entry.agencyName ?? 'Votre agence',
                    subtitle: entry.leaseReference == null
                        ? null
                        : 'Bail ${entry.leaseReference}',
                    leading: PlancheAvatar(
                      initials: PlancheAvatar.initialsOf(
                        entry.agencyName ?? 'Agence',
                      ),
                      size: PlancheAvatarSize.small,
                    ),
                    trailing: entry == option
                        ? const Icon(
                            PlancheIcons.checkmark,
                            size: 20,
                            color: PlancheColors.accent,
                          )
                        : null,
                    showChevron: false,
                    semanticLabel:
                        '${entry.label}${entry == option ? ', choisi' : ''}',
                    onTap: () => setState(() => _chosen = entry),
                  ),
              ],
            ),
    );
  }
}
