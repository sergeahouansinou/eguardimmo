import 'dart:typed_data';

import '../../../core/services/api_client.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/state/list_page.dart';
import '../../../core/utils/json_reader.dart';
import '../models/compose_option.dart';
import '../models/messaging_scope.dart';
import '../models/team_recipient.dart';
import '../models/thread.dart';
import '../models/thread_message.dart';
import 'message_form.dart';

enum ThreadFilter(final String wire, final String label) {
  all('all', 'Toutes'),
  unread('unread', 'Non lues'),
  awaiting('awaiting', 'À répondre'),
  sent('sent', 'Envoyées'),
  archived('archived', 'Archivées'),
}

class const ThreadsService(final ApiClient _api) {
  static const listPageSize = 25;
  static const messagesPageSize = 50;

  /// `GET …/conversations` : `{data: [fil], meta: {has_more, next_cursor}}`.
  /// Booléens en `1` : la règle `boolean` du serveur refuse « true ». Les fils
  /// internes sont paginés par page : le « curseur » est alors le numéro de la
  /// page suivante.
  Future<ListPage<ThreadSummary>> list(
    ThreadsEndpoint endpoint, {
    ThreadFilter filter = ThreadFilter.all,
    String? cursor,
    String? search,
  }) async {
    final scope = endpoint.scope;
    final internal = endpoint.kind == ThreadKind.internal;
    final body = await _api.get(
      endpoint.conversations,
      query: {
        'per_page': listPageSize,
        if (internal) 'page': _page(cursor) else 'cursor': ?cursor,
        if (scope.isStaff) 'kind': ?endpoint.kind?.wire,
        if (filter != ThreadFilter.all &&
            (scope.isStaff || filter != ThreadFilter.unread))
          'tab': filter.wire,
        if (!scope.isStaff && filter == ThreadFilter.unread) 'unread': '1',
        if ((internal || !scope.isStaff) && search != null && search.isNotEmpty)
          'search': search,
      },
    );
    final root = Json.object(body, endpoint.conversations);
    if (internal) return _internalPage(root);
    return ListPage<ThreadSummary>(
      items: [
        for (final entry in Json.dataList(root, endpoint.conversations))
          _summary(scope, Json.object(entry, 'conversation')),
      ],
      nextCursor: Json.stringOrNull(Json.child(root, 'meta'), 'next_cursor'),
    );
  }

  /// `GET …/conversations/external?q=` : recherche par sujet ou nom de la
  /// fiche dans un type de fil ; pagination par page.
  Future<ListPage<ThreadSummary>> search(
    ThreadsEndpoint endpoint, {
    required String query,
    String? cursor,
  }) async {
    final root = Json.object(
      await _api.get(
        endpoint.external,
        query: {
          'q': query,
          'tab': ?endpoint.kind?.wire,
          'page': _page(cursor),
          'per_page': listPageSize,
        },
      ),
      endpoint.external,
    );
    final meta = Json.child(root, 'meta');
    final page = Json.integer(meta, 'page');
    return ListPage<ThreadSummary>(
      items: [
        for (final entry in Json.dataList(root, endpoint.external))
          _summary(endpoint.scope, Json.object(entry, 'conversation')),
      ],
      nextCursor: page < Json.integer(meta, 'last_page') ? '${page + 1}' : null,
    );
  }

  Future<UnreadCounts> unread(ThreadsEndpoint endpoint) async =>
      UnreadCounts.fromJson(
        Json.data(await _api.get(endpoint.unread), 'non lus'),
      );

  Future<List<TeamRecipient>> recipients(ThreadsEndpoint endpoint) async => [
    for (final entry in Json.dataList(
      await _api.get(endpoint.recipients),
      endpoint.recipients,
    ))
      TeamRecipient.fromJson(Json.object(entry, 'collègue')),
  ];

  Future<ThreadDetail> show(ThreadsEndpoint endpoint, String id) async =>
      _detail(
        endpoint.scope,
        Json.data(await _api.get(endpoint.conversation(id)), 'conversation'),
      );

  /// Sans `after` : les messages les plus récents, `next_cursor` remonte
  /// l'historique. Avec `after` : ceux qui suivent ce message (404
  /// `message_not_found` si le repère est inconnu).
  Future<MessagesPage> messages(
    ThreadsEndpoint endpoint,
    String id, {
    String? after,
    String? cursor,
  }) async {
    final scope = endpoint.scope;
    final root = Json.object(
      await _api.get(
        endpoint.messages(id),
        query: {
          'per_page': messagesPageSize,
          'after': ?after,
          'cursor': ?cursor,
        },
      ),
      endpoint.messages(id),
    );
    final meta = Json.child(root, 'meta');
    return MessagesPage(
      items: [
        for (final entry in Json.dataList(root, 'messages'))
          _message(scope, Json.object(entry, 'message')),
      ],
      hasMore: Json.boolean(meta, 'has_more'),
      nextCursor: Json.stringOrNull(meta, 'next_cursor'),
      status: ThreadStatus.parse(Json.string(meta, 'status')),
      counterpartReadAt: Json.dateOrNull(
        meta,
        scope.isStaff ? 'counterpart_last_read_at' : 'agency_last_read_at',
      ),
      canReply: scope.isStaff ? null : Json.boolean(meta, 'can_reply'),
    );
  }

  /// `client_id` rejoue le même envoi (200 au lieu de 201) sans le doubler.
  /// Un fil interne répond par le fil entier : le message envoyé en est le
  /// dernier.
  Future<ThreadMessage> post(
    ThreadsEndpoint endpoint,
    String id, {
    required String body,
    required String clientId,
    List<PickedAttachment> attachments = const [],
    bool internal = false,
  }) async {
    final answer = await _api.post(
      endpoint.messages(id),
      body: attachments.isEmpty
          ? {'body': body, 'client_id': clientId}
          : messageForm({'body': body, 'client_id': clientId}, attachments),
    );
    if (internal) {
      final sent = _detail(
        endpoint.scope,
        Json.data(answer, 'conversation'),
      ).latest;
      if (sent == null) {
        throw const FormatException('Fil interne sans message après l’envoi');
      }
      return sent;
    }
    return _message(endpoint.scope, Json.data(answer, 'message'));
  }

  Future<void> markRead(ThreadsEndpoint endpoint, String id) async {
    await _api.patch(endpoint.conversation(id), body: {'read': true});
  }

  /// Marque lu ou non lu, archive ou désarchive (`PATCH …/conversations/{id}`).
  Future<void> setState(
    ThreadsEndpoint endpoint,
    String id, {
    bool? read,
    bool? archived,
  }) async {
    await _api.patch(
      endpoint.conversation(id),
      body: {'read': ?read, 'archived': ?archived},
    );
  }

  Future<ThreadSummary> setStatus(
    ThreadsEndpoint endpoint,
    String id,
    ThreadStatus status,
  ) async => _detail(
    endpoint.scope,
    Json.data(
      await _api.patch(
        endpoint.conversation(id),
        body: {'status': status.wire},
      ),
      'conversation',
    ),
  ).summary;

  Future<List<ComposeOption>> options(ThreadsEndpoint endpoint) async => [
    for (final entry in Json.dataList(
      await _api.get(endpoint.options),
      endpoint.options,
    ))
      ComposeOption.fromJson(Json.object(entry, 'option')),
  ];

  Future<ThreadDetail> open(
    ThreadsEndpoint endpoint, {
    required String leaseId,
    required String subject,
    required String body,
    required String clientId,
  }) async => _detail(
    endpoint.scope,
    Json.data(
      await _api.post(
        endpoint.conversations,
        body: {
          'lease_id': leaseId,
          'subject': subject,
          'body': body,
          'client_id': clientId,
        },
      ),
      'conversation',
    ),
  );

  /// Nouveau fil de l'équipe : `partyId` et `leaseId` (locataire),
  /// `partyId` et `mandateId` facultatif (mandant), `recipientId` (collègue).
  /// Multipart seulement avec des pièces jointes.
  Future<ThreadDetail> openStaff(
    ThreadsEndpoint endpoint, {
    required ThreadKind kind,
    required String subject,
    required String body,
    required String clientId,
    String? recipientId,
    String? partyId,
    String? leaseId,
    String? mandateId,
    List<PickedAttachment> attachments = const [],
  }) async {
    final fields = {
      'kind': kind.wire,
      'recipient_id': ?recipientId,
      'party_id': ?partyId,
      'lease_id': ?leaseId,
      'mandate_id': ?mandateId,
      'subject': subject,
      'body': body,
      'client_id': clientId,
    };
    return _detail(
      endpoint.scope,
      Json.data(
        await _api.post(
          endpoint.conversations,
          body: attachments.isEmpty ? fields : messageForm(fields, attachments),
        ),
        'conversation',
      ),
    );
  }

  /// Retrait d'un message : renvoie le message tel que le serveur le montre
  /// désormais (corps remplacé, pièces retirées).
  Future<ThreadMessage> redact(
    ThreadsEndpoint endpoint,
    String id,
    String messageId,
  ) async => _message(
    endpoint.scope,
    Json.data(
      await _api.post(
        endpoint.redaction(id, messageId),
        body: <String, Object?>{},
      ),
      'message',
    ),
  );

  Future<ThreadSummary> mute(
    ThreadsEndpoint endpoint,
    String id, {
    required int days,
    required String reason,
  }) async => _detail(
    endpoint.scope,
    Json.data(
      await _api.post(
        endpoint.mute(id),
        body: {'days': days, 'reason': reason},
      ),
      'conversation',
    ),
  ).summary;

  Future<ThreadSummary> unmute(ThreadsEndpoint endpoint, String id) async =>
      _detail(
        endpoint.scope,
        Json.data(await _api.delete(endpoint.mute(id)), 'conversation'),
      ).summary;

  Future<Uint8List> downloadAttachment(
    ThreadsEndpoint endpoint,
    String attachmentId,
  ) => _api.download(
    endpoint.attachment(attachmentId),
    allowedContentTypes: ApiClient.attachmentContentTypes,
  );

  /// Le détail d'un fil de l'équipe n'a ni `kind` ni `messages_meta` : les
  /// auteurs y sont des identifiants, résolus par les participants.
  ThreadDetail _detail(MessagingScope scope, Map<String, Object?> json) {
    if (scope.isStaff && !json.containsKey('kind')) return _internal(json);
    final meta = Json.child(json, 'messages_meta');
    return ThreadDetail(
      summary: _summary(scope, json),
      messages: [
        for (final entry in Json.list(json['messages'], 'messages'))
          _message(scope, Json.object(entry, 'message')),
      ],
      earlierCursor: Json.boolean(meta, 'has_more')
          ? Json.stringOrNull(meta, 'next_cursor')
          : null,
    );
  }

  ThreadDetail _internal(Map<String, Object?> json) {
    final viewerId = Json.string(json, 'viewer_id');
    final names = {
      for (final entry in Json.list(json['participants'], 'participants'))
        Json.string(Json.object(entry, 'participant'), 'id'): Json.string(
          Json.object(entry, 'participant'),
          'name',
        ),
    };
    return ThreadDetail(
      summary: ThreadSummary.fromInternal(json, viewerId: viewerId),
      messages: [
        for (final entry in Json.list(json['messages'], 'messages'))
          ThreadMessage.fromInternal(
            Json.object(entry, 'message'),
            viewerId: viewerId,
            names: names,
          ),
      ],
      earlierCursor: null,
    );
  }

  ListPage<ThreadSummary> _internalPage(Map<String, Object?> root) {
    final viewerId = Json.string(root, 'viewer_id');
    final meta = Json.child(root, 'meta');
    final page = Json.integer(meta, 'current_page');
    return ListPage<ThreadSummary>(
      items: [
        for (final entry in Json.dataList(root, 'conversations'))
          ThreadSummary.fromInternal(
            Json.object(entry, 'conversation'),
            viewerId: viewerId,
          ),
      ],
      nextCursor: page < Json.integer(meta, 'last_page') ? '${page + 1}' : null,
    );
  }

  static int _page(String? cursor) => int.tryParse(cursor ?? '') ?? 1;

  ThreadSummary _summary(MessagingScope scope, Map<String, Object?> json) =>
      scope.isStaff
      ? ThreadSummary.fromStaff(json)
      : ThreadSummary.fromCounterpart(json);

  ThreadMessage _message(MessagingScope scope, Map<String, Object?> json) =>
      scope.isStaff
      ? ThreadMessage.fromStaff(json)
      : ThreadMessage.fromCounterpart(json);
}
