import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/api_client.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/messaging_scope.dart';
import '../services/compose_directory_service.dart';
import '../services/threads_service.dart';
import '../viewmodels/new_staff_thread_viewmodel.dart';
import 'new_conversation_body.dart';

/// Nouvelle conversation de l'équipe : locataire (et son bail), mandant ou
/// collègue, choisi par recherche d'au moins deux caractères.
class const NewStaffConversation({
  super.key,
  required final MessagingScope scope,
  required final ValueChanged<String> onCreated,
  required final VoidCallback onCancel,
  final ThreadKind? kind,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      key: ValueKey('new|${scope.key}'),
      create: (context) => NewStaffThreadViewModel(
        context.read<ThreadsService>(),
        ComposeDirectoryService(context.read<ApiClient>()),
        ThreadsEndpoint(scope),
        initialKind: kind ?? ThreadKind.tenant,
      )..start(),
      child: _Form(onCreated: onCreated, onCancel: onCancel),
    );
  }
}

String _role(ThreadKind kind) => switch (kind) {
  ThreadKind.tenant => 'Locataire',
  ThreadKind.owner => 'Mandant',
  ThreadKind.internal => 'Équipe',
};

class const _Form({
  required final ValueChanged<String> onCreated,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  Future<void> _start(
    BuildContext context,
    NewStaffThreadViewModel viewModel,
    String subject,
    String body,
  ) async {
    await viewModel.submit(subject: subject, body: body);
    final id = viewModel.createdId;
    if (id != null && context.mounted) onCreated(id);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewStaffThreadViewModel>();
    final chosen = viewModel.recipient != null || viewModel.colleague != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.kinds.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
            child: PlancheSelectField<ThreadKind>(
              label: 'Type de destinataire',
              placeholder: 'Choisir un type',
              selected: viewModel.kind,
              onSelected: viewModel.selectKind,
              options: [
                for (final kind in viewModel.kinds)
                  PlancheOption(value: kind, label: _role(kind)),
              ],
            ),
          ),
        NewConversationBody(
          submitting: viewModel.submitting,
          error: viewModel.error,
          onCancel: onCancel,
          onStart: (subject, body) => _start(context, viewModel, subject, body),
          recipient: chosen
              ? _Chosen(viewModel: viewModel)
              : _Picker(viewModel: viewModel),
        ),
      ],
    );
  }
}

class const _Chosen({required final NewStaffThreadViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final recipient = viewModel.recipient;
    final colleague = viewModel.colleague;
    final name = recipient?.name ?? colleague?.name ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PlancheList(
          children: [
            PlancheRow(
              title: name,
              subtitle: recipient?.detail ?? colleague?.roleLabel,
              leading: PlancheAvatar(
                initials: PlancheAvatar.initialsOf(name),
                size: PlancheAvatarSize.small,
              ),
              trailing: PlancheTextButton(
                label: 'Changer',
                small: true,
                onPressed: viewModel.clearRecipient,
              ),
            ),
          ],
        ),
        if (viewModel.kind == ThreadKind.tenant) _Leases(viewModel: viewModel),
      ],
    );
  }
}

class const _Leases({required final NewStaffThreadViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (viewModel.loadingLeases) {
      return const Center(child: CircularProgressIndicator());
    }
    if (viewModel.leaseError case final message?) {
      return PlancheErrorState(message: message, onRetry: viewModel.loadLeases);
    }
    if (viewModel.leases.isEmpty) {
      return const PlancheNote(
        icon: PlancheIcons.exclamationmarkCircle,
        tone: PlancheTone.warning,
        text: 'Ce locataire n’a aucun bail sur lequel écrire.',
      );
    }
    if (viewModel.leases.length == 1) {
      return PlancheNote(
        icon: PlancheIcons.docText,
        text: 'Bail : ${viewModel.leases.first.label}',
      );
    }
    return PlancheList(
      children: [
        for (final lease in viewModel.leases)
          PlancheRow(
            title: lease.label,
            icon: PlancheIcons.docText,
            iconTone: PlancheTone.neutral,
            showChevron: false,
            semanticLabel:
                '${lease.label}${lease == viewModel.lease ? ', choisi' : ''}',
            trailing: lease == viewModel.lease
                ? Icon(
                    PlancheIcons.checkmark,
                    size: 20,
                    color: PlancheColors.accent,
                  )
                : null,
            onTap: () => viewModel.chooseLease(lease),
          ),
      ],
    );
  }
}

class const _Picker({required final NewStaffThreadViewModel viewModel})
    extends StatefulWidget {
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState() extends State<_Picker> {
  static const _minChars = 2;
  static const _resultsHeight = 240.0;
  static const _delay = Duration(milliseconds: 400);

  final _controller = TextEditingController();
  Timer? _debounce;
  String _typed = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _typed = value.trim());
    _debounce?.cancel();
    if (_typed.isNotEmpty && _typed.length < _minChars) return;
    _debounce = Timer(_delay, () => widget.viewModel.search(_typed));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final internal = viewModel.kind == ThreadKind.internal;
    final short = _typed.isNotEmpty && _typed.length < _minChars;
    final team = [
      for (final colleague in viewModel.team)
        if (_typed.isEmpty ||
            colleague.name.toLowerCase().contains(_typed.toLowerCase()))
          colleague,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PlancheSearchField(
          controller: _controller,
          placeholder: 'Rechercher un utilisateur…',
          label: 'Rechercher un utilisateur',
          onChanged: _onChanged,
          onSubmitted: _onChanged,
        ),
        if (short)
          const PlancheNote(text: 'Tapez au moins 2 caractères')
        else if (viewModel.loadingResults)
          const Center(child: CircularProgressIndicator())
        else if (viewModel.resultsError case final message?)
          PlancheErrorState(
            message: message,
            onRetry: () => viewModel.search(_typed),
          )
        else if (internal ? team.isEmpty : viewModel.results.isEmpty)
          const PlancheEmpty(title: 'Aucun utilisateur trouvé')
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _resultsHeight),
            child: SingleChildScrollView(
              child: PlancheList(
                children: [
                  if (internal)
                    for (final colleague in team)
                      _Choice(
                        name: colleague.name,
                        role: colleague.roleLabel,
                        onTap: () => viewModel.chooseColleague(colleague),
                      )
                  else
                    for (final result in viewModel.results)
                      _Choice(
                        name: result.name,
                        role: _role(viewModel.kind),
                        onTap: () => unawaited(viewModel.choose(result)),
                      ),
                ],
              ),
            ),
          ),
        if (!internal && viewModel.hasMore && !short)
          PlancheTextButton(
            label: viewModel.loadingMore ? 'Chargement…' : 'Afficher plus',
            onPressed: viewModel.loadingMore ? null : viewModel.loadMore,
          ),
      ],
    );
  }
}

class const _Choice({
  required final String name,
  required final String role,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRow(
      title: name,
      subtitle: role,
      leading: PlancheAvatar(
        initials: PlancheAvatar.initialsOf(name),
        size: PlancheAvatarSize.small,
      ),
      semanticLabel: '$name, $role',
      onTap: onTap,
    );
  }
}
