import 'dart:async';

import 'package:eguardimmo/core/services/api_exception.dart';

import 'fakes.dart';
import 'fixtures.dart';

/// Réponses de `/marketplace/videos` : mêmes clés que `VideoResource`,
/// `VideoCommentResource`, `VideoShareResource` et `VideoReactionResource`.
abstract final class VideoFixtures() {
  static const first = 'm4x7k2q9w3vb';
  static const second = 'p6d8f3h5j7ns';
  static const third = 'r3t5y7u9i2oa';
  static const agencyRef = 'q8w3e6r9t2yu';
  static const base = 'https://api.eguardimmo.test/api/v1/marketplace/videos';

  static String streamUrl(String ref) => '$base/$ref/stream';

  static Map<String, Object?> video({
    String ref = first,
    String? agencyRefValue = agencyRef,
    String agencyName = 'Agence Mandat Sud',
    String title = 'Villa avec jardin et garage',
    String? city = 'Limeil-Brévannes',
    int priceMinor = 145000,
    String priceUnit = 'month',
    String kind = 'long_term',
    String caption =
        'Belle villa de 140 m² avec jardin arboré et garage double, à dix '
        'minutes du RER D. Quatre chambres, cuisine équipée, DPE B. Visite '
        'possible cette semaine.',
    List<String> tags = const ['#longuedurée', '#maison', '#140m2', '#4ch'],
    bool withPoster = false,
    int likes = 128,
    int comments = 2,
    int saves = 14,
    int shares = 9,
    bool liked = false,
    bool saved = false,
    bool mine = false,
  }) => {
    'ref': ref,
    'agency': {'ref': agencyRefValue, 'name': agencyName},
    'listing': {
      'ref': Fixtures.listingRef,
      'title': title,
      'city': city,
      'price': Fixtures.money(priceMinor),
      'price_unit': priceUnit,
      'kind': kind,
    },
    'caption': caption,
    'tags': tags,
    'poster_url': withPoster ? '$base/$ref/poster' : null,
    'video_url': streamUrl(ref),
    'duration_seconds': 48,
    'likes': likes,
    'comments': comments,
    'saves': saves,
    'shares': shares,
    'liked': liked,
    'saved': saved,
    'mine': mine,
  };

  static Map<String, Object?> comment({
    String id = '0193a5e3-0000-7000-8000-0000000000c1',
    String name = 'Ariane E.',
    String initials = 'AE',
    String text = 'Le jardin est-il clôturé ?',
    String createdAt = '2026-11-09T10:00:00+00:00',
    String? parentId,
    bool mine = false,
  }) => {
    'id': id,
    'author': {'name': name, 'initials': initials},
    'text': text,
    'created_at': createdAt,
    'parent_id': parentId,
    'mine': mine,
  };

  static Map<String, Object?> comments(
    List<Map<String, Object?>> items, {
    int? total,
    String? next,
  }) => {
    'data': items,
    'meta': {
      'has_more': next != null,
      'next_cursor': next,
      'total': total ?? items.length,
    },
    'total': total ?? items.length,
  };

  static Map<String, Object?> share(String ref, int shares) => {
    'data': {'url': 'https://sebook.test/videos/$ref', 'shares': shares},
  };

  static Map<String, Object?> reaction({required bool active, int count = 1}) =>
      {
        'data': {'active': active, 'count': count},
      };

  static Map<String, Object?> report(String reason) => {
    'data': {
      'id': '0193a5e3-0000-7000-8000-0000000000d1',
      'reason': reason,
      'created_at': '2026-11-15T12:00:00+00:00',
    },
  };
}

/// Faux serveur des vidéos : garde l'état (j'aime, enregistrés, commentaires)
/// et trace les appels ; `failures` force l'erreur d'une route, `gates` retient
/// la réponse jusqu'à ce que le test la libère.
class FakeVideoServer({
  required final List<Map<String, Object?>> videos,
  final String? nextCursor,
  final List<Map<String, Object?>> secondPage = const [],
}) {
  final Map<String, List<Map<String, Object?>>> comments = {};
  final Map<String, ApiException> failures = {};
  final Map<String, Completer<void>> gates = {};
  final List<RecordedCall> posted = [];

  static final RegExp _route = RegExp(
    r'^/marketplace/videos(?:/([a-z2-9]{12})(?:/(like|save|share|comments|reports)(?:/([^/]+))?)?)?$',
  );

  Object? call(RecordedCall request) {
    final match = _route.firstMatch(request.path);
    if (match == null) return null;
    final ref = match.group(1);
    final action = match.group(2);
    final extra = match.group(3);
    final key = '${request.method} ${action ?? 'video'}';
    final gate = gates[key];
    if (gate != null) {
      return gate.future.then((_) {
        final failure = failures[key];
        if (failure != null) throw failure;
        return _answer(request, ref, action, extra);
      });
    }
    return failures[key] ?? _answer(request, ref, action, extra);
  }

  Object? _answer(
    RecordedCall request,
    String? ref,
    String? action,
    String? extra,
  ) {
    if (ref == null) {
      final after = request.query?['after'];
      if (after == null) return Fixtures.page(videos, next: nextCursor);
      return Fixtures.page(secondPage);
    }
    final video = videos
        .followedBy(secondPage)
        .firstWhere(
          (entry) => entry['ref'] == ref,
          orElse: () => <String, Object?>{},
        );
    switch ((request.method, action)) {
      case ('GET', 'comments'):
        final list = comments[ref] ?? [];
        return VideoFixtures.comments(list);
      case ('PUT', 'like') || ('DELETE', 'like'):
        final active = request.method == 'PUT';
        video['liked'] = active;
        return VideoFixtures.reaction(
          active: active,
          count: video['likes']! as int,
        );
      case ('PUT', 'save') || ('DELETE', 'save'):
        final active = request.method == 'PUT';
        video['saved'] = active;
        return VideoFixtures.reaction(
          active: active,
          count: video['saves']! as int,
        );
      case ('POST', 'share'):
        posted.add(request);
        return VideoFixtures.share(ref, (video['shares']! as int) + 1);
      case ('POST', 'comments'):
        posted.add(request);
        final body = request.body! as Map<String, Object?>;
        final created = VideoFixtures.comment(
          id: '0193a5e3-0000-7000-8000-0000000000f${(comments[ref]?.length ?? 0) + 1}',
          name: 'Koffi A.',
          initials: 'KA',
          text: body['text']! as String,
          createdAt: Fixtures.today.toUtc().toIso8601String(),
          parentId: body['parent_id'] as String?,
          mine: true,
        );
        (comments[ref] ??= []).add(created);
        return {'data': created};
      case ('DELETE', 'comments'):
        comments[ref]?.removeWhere((entry) => entry['id'] == extra);
        return null;
      case ('POST', 'reports'):
        posted.add(request);
        return VideoFixtures.report(
          (request.body! as Map<String, Object?>)['reason']! as String,
        );
      case ('DELETE', null):
        videos.removeWhere((entry) => entry['ref'] == ref);
        return null;
    }
    return null;
  }
}
