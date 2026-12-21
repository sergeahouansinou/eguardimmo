import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/api_error_text.dart';
import '../../../core/utils/idempotency_key.dart';
import '../models/attachment_rules.dart';
import '../models/messaging_scope.dart';
import '../models/recipient_choice.dart';
import '../models/team_recipient.dart';
import '../services/compose_directory_service.dart';
import '../services/threads_service.dart';

/// Nouveau fil de l'équipe : le type (locataire, mandant, collègue) décide du
/// destinataire à choisir et des identifiants envoyés. L'identifiant
/// d'idempotence ne change que si le contenu change : un renvoi après coupure
/// ne crée pas deux fils.
class NewStaffThreadViewModel(
  final ThreadsService _threads,
  final ComposeDirectoryService _directory,
  final ThreadsEndpoint _endpoint, {
  final ThreadKind initialKind = ThreadKind.tenant,
  final AppLogger logger = const AppLogger(),
  final String Function() newClientId = IdempotencyKey.generate,
}) extends ChangeNotifier {
  static const subjectMaxLength = 140;
  static const bodyMaxLength = 5000;

  late ThreadKind _kind = _endpoint.scope.inboxKinds.contains(initialKind)
      ? initialKind
      : _endpoint.scope.inboxKinds.first;
  bool _disposed = false;
  int _ticket = 0;
  String _query = '';
  int _page = 1;
  List<RecipientChoice> _results = const [];
  bool _hasMore = false;
  bool _loadingResults = false;
  bool _loadingMore = false;
  String? _resultsError;
  RecipientChoice? _recipient;
  List<LeaseChoice> _leases = const [];
  LeaseChoice? _lease;
  bool _loadingLeases = false;
  String? _leaseError;
  List<TeamRecipient> _team = const [];
  TeamRecipient? _colleague;
  bool _submitting = false;
  String? _error;
  String? _createdId;
  String? _fingerprint;
  String? _clientId;

  ThreadKind get kind => _kind;
  List<ThreadKind> get kinds => _endpoint.scope.inboxKinds;
  String get query => _query;
  List<RecipientChoice> get results => _results;
  bool get hasMore => _hasMore;
  bool get loadingResults => _loadingResults;
  bool get loadingMore => _loadingMore;
  String? get resultsError => _resultsError;
  RecipientChoice? get recipient => _recipient;
  List<LeaseChoice> get leases => _leases;
  LeaseChoice? get lease => _lease;
  bool get loadingLeases => _loadingLeases;
  String? get leaseError => _leaseError;
  List<TeamRecipient> get team => _team;
  TeamRecipient? get colleague => _colleague;
  bool get submitting => _submitting;
  String? get error => _error;
  String? get createdId => _createdId;

  Future<void> start() => _loadChoices();

  Future<void> selectKind(ThreadKind kind) async {
    if (kind == _kind || _submitting) return;
    _kind = kind;
    _query = '';
    _recipient = null;
    _lease = null;
    _leases = const [];
    _colleague = null;
    _error = null;
    await _loadChoices();
  }

  Future<void> search(String query) async {
    _query = query.trim();
    await _loadChoices();
  }

  Future<void> loadMore() async {
    if (!_hasMore || _loadingMore || _loadingResults) return;
    _loadingMore = true;
    _resultsError = null;
    _notify();
    final ticket = _ticket;
    try {
      final next = await _fetchPage(_page + 1);
      if (ticket != _ticket) return;
      _page += 1;
      _results = [..._results, ...next.items];
      _hasMore = next.hasMore;
    } on ApiException catch (error) {
      _resultsError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Page suivante impossible', error: error, stack: stack);
      _resultsError = AsyncViewModel.genericFailure;
    } finally {
      _loadingMore = false;
      _notify();
    }
  }

  Future<void> choose(RecipientChoice recipient) async {
    _recipient = recipient;
    _lease = null;
    _leases = const [];
    _leaseError = null;
    _error = null;
    _notify();
    if (_kind == ThreadKind.tenant) await loadLeases();
  }

  Future<void> loadLeases() async {
    final recipient = _recipient;
    if (recipient == null) return;
    _loadingLeases = true;
    _leaseError = null;
    _notify();
    try {
      final leases = await _directory.leases(_endpoint, recipient.partyId);
      if (recipient != _recipient) return;
      _leases = leases;
      _lease = leases.length == 1 ? leases.first : null;
    } on ApiException catch (error) {
      _leaseError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Baux illisibles', error: error, stack: stack);
      _leaseError = AsyncViewModel.genericFailure;
    } finally {
      _loadingLeases = false;
      _notify();
    }
  }

  void clearRecipient() {
    _recipient = null;
    _lease = null;
    _leases = const [];
    _colleague = null;
    _error = null;
    _notify();
  }

  void chooseLease(LeaseChoice lease) {
    _lease = lease;
    _error = null;
    _notify();
  }

  void chooseColleague(TeamRecipient colleague) {
    _colleague = colleague;
    _error = null;
    _notify();
  }

  Future<void> submit({
    required String subject,
    required String body,
    List<PickedAttachment> attachments = const [],
  }) async {
    if (_submitting) return;
    final missing = _missingChoice();
    final problem = AttachmentRules.problem(attachments);
    if (missing != null || problem != null) {
      _error = missing ?? problem;
      _notify();
      return;
    }
    final cleanSubject = subject.trim();
    final cleanBody = body.trim();
    final fingerprint = [
      _kind.wire,
      _recipient?.partyId,
      _lease?.id,
      _colleague?.id,
      cleanSubject,
      cleanBody,
      for (final file in attachments) '${file.name}:${file.bytes.length}',
    ].join('|');
    if (fingerprint != _fingerprint) {
      _fingerprint = fingerprint;
      _clientId = newClientId();
    }
    _submitting = true;
    _error = null;
    _notify();
    try {
      final detail = await _threads.openStaff(
        _endpoint,
        kind: _kind,
        subject: cleanSubject,
        body: cleanBody,
        clientId: _clientId!,
        recipientId: _colleague?.id,
        partyId: _recipient?.partyId,
        leaseId: _lease?.id,
        mandateId: _kind == ThreadKind.owner ? _recipient?.mandateId : null,
        attachments: attachments,
      );
      _createdId = detail.summary.id;
    } on ApiException catch (error) {
      _error = _messageOf(error);
    } on Exception catch (error, stack) {
      logger.error('Ouverture du fil impossible', error: error, stack: stack);
      _error = AsyncViewModel.genericFailure;
    } finally {
      _submitting = false;
      _notify();
    }
  }

  String? _missingChoice() => switch (_kind) {
    ThreadKind.internal when _colleague == null => 'Choisissez un collègue.',
    ThreadKind.tenant when _recipient == null => 'Choisissez un locataire.',
    ThreadKind.tenant when _lease == null => 'Choisissez le bail concerné.',
    ThreadKind.owner when _recipient == null => 'Choisissez un propriétaire.',
    _ => null,
  };

  String _messageOf(ApiException error) =>
      error.fieldErrors.values.firstOrNull?.firstOrNull ??
      ApiErrorText.of(error);

  Future<void> _loadChoices() async {
    final ticket = ++_ticket;
    _loadingResults = true;
    _loadingMore = false;
    _resultsError = null;
    _page = 1;
    _results = const [];
    _hasMore = false;
    _notify();
    try {
      if (_kind == ThreadKind.internal) {
        final team = await _threads.recipients(_endpoint);
        if (ticket == _ticket) _team = team;
      } else {
        final page = await _fetchPage(1);
        if (ticket != _ticket) return;
        _results = page.items;
        _hasMore = page.hasMore;
      }
    } on ApiException catch (error) {
      if (ticket == _ticket) _resultsError = ApiErrorText.of(error);
    } on Exception catch (error, stack) {
      logger.error('Destinataires illisibles', error: error, stack: stack);
      if (ticket == _ticket) _resultsError = AsyncViewModel.genericFailure;
    } finally {
      if (ticket == _ticket) {
        _loadingResults = false;
        _notify();
      }
    }
  }

  Future<RecipientPage> _fetchPage(int page) => _kind == ThreadKind.owner
      ? _directory.mandants(_endpoint, query: _query, page: page)
      : _directory.tenants(_endpoint, query: _query, page: page);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
