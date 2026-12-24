import '../../../core/utils/cursor_pages.dart';
import '../../../core/utils/json_reader.dart';
import 'listing_enums.dart';
import 'money.dart';

class const VideoAgency({
  required final String? ref,
  required final String name,
}) {
  factory VideoAgency.fromJson(Map<String, Object?> json) => VideoAgency(
    ref: Json.stringOrNull(json, 'ref'),
    name: Json.string(json, 'name'),
  );

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty
        ? '?'
        : String.fromCharCode(trimmed.runes.first).toUpperCase();
  }
}

class const VideoListing({
  required final String ref,
  required final String title,
  required final String? city,
  required final Money price,
  required final PriceUnit priceUnit,
  required final ListingKind kind,
}) {
  factory VideoListing.fromJson(Map<String, Object?> json) => VideoListing(
    ref: Json.string(json, 'ref'),
    title: Json.string(json, 'title'),
    city: Json.stringOrNull(json, 'city'),
    price: Money.fromJson(json, 'price'),
    priceUnit: PriceUnit.parse(Json.string(json, 'price_unit')),
    kind: ListingKind.parse(Json.string(json, 'kind')),
  );
}

/// Vidéo d'annonce du flux public (`/marketplace/videos`) ; `liked`, `saved`
/// et `mine` ne sont renseignés que pour un compte connecté.
class const ListingVideo({
  required final String ref,
  required final VideoAgency agency,
  required final VideoListing listing,
  required final String caption,
  required final List<String> tags,
  required final String? posterUrl,
  required final String videoUrl,
  required final int durationSeconds,
  required final int likes,
  required final int comments,
  required final int saves,
  required final int shares,
  required final bool liked,
  required final bool saved,
  required final bool mine,
}) {
  factory ListingVideo.fromJson(Map<String, Object?> json) => ListingVideo(
    ref: Json.string(json, 'ref'),
    agency: VideoAgency.fromJson(Json.child(json, 'agency')),
    listing: VideoListing.fromJson(Json.child(json, 'listing')),
    caption: Json.stringOrNull(json, 'caption') ?? '',
    tags: Json.strings(json, 'tags'),
    posterUrl: Json.stringOrNull(json, 'poster_url'),
    videoUrl: Json.string(json, 'video_url'),
    durationSeconds: Json.integer(json, 'duration_seconds'),
    likes: Json.integer(json, 'likes'),
    comments: Json.integer(json, 'comments'),
    saves: Json.integer(json, 'saves'),
    shares: Json.integer(json, 'shares'),
    liked: Json.boolean(json, 'liked'),
    saved: Json.boolean(json, 'saved'),
    mine: Json.boolean(json, 'mine'),
  );

  ListingVideo copyWith({
    int? likes,
    int? comments,
    int? saves,
    int? shares,
    bool? liked,
    bool? saved,
  }) => ListingVideo(
    ref: ref,
    agency: agency,
    listing: listing,
    caption: caption,
    tags: tags,
    posterUrl: posterUrl,
    videoUrl: videoUrl,
    durationSeconds: durationSeconds,
    likes: likes ?? this.likes,
    comments: comments ?? this.comments,
    saves: saves ?? this.saves,
    shares: shares ?? this.shares,
    liked: liked ?? this.liked,
    saved: saved ?? this.saved,
    mine: mine,
  );
}

/// Page du flux : `meta.next_cursor` est null en fin de liste.
class const VideoFeed({
  required final List<ListingVideo> items,
  required final String? nextCursor,
  final bool loadingMore = false,
  final String? moreFailure,
}) {
  factory VideoFeed.fromBody(Object? body) {
    final page = CursorPages.parse(
      body,
      '/marketplace/videos',
      ListingVideo.fromJson,
    );
    return VideoFeed(items: page.items, nextCursor: page.nextCursor);
  }

  bool get hasMore => nextCursor != null;

  VideoFeed copyWith({
    List<ListingVideo>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? loadingMore,
    String? moreFailure,
    bool clearFailure = false,
  }) => VideoFeed(
    items: items ?? this.items,
    nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
    loadingMore: loadingMore ?? this.loadingMore,
    moreFailure: clearFailure ? null : (moreFailure ?? this.moreFailure),
  );
}

/// Réponse de `POST /videos/{ref}/share` : lien à partager et, si le serveur
/// le renvoie, le compteur de partages à jour.
class const VideoShare({
  required final String url,
  required final int? shares,
}) {
  factory VideoShare.fromJson(Map<String, Object?> json) => VideoShare(
    url: Json.string(json, 'url'),
    shares: Json.integerOrNull(json, 'shares'),
  );
}

enum VideoReportReason(final String wire, final String label) {
  inappropriate('inappropriate', 'Contenu inapproprié'),
  spam('spam', 'Spam'),
  copyright('copyright', 'Atteinte aux droits d’auteur'),
  violence('violence', 'Violence'),
  other('other', 'Autre'),
}
