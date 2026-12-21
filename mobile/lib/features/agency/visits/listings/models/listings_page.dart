import '../../../../../core/utils/json_reader.dart';
import 'listing.dart';
import 'listing_enums.dart';

class const ListingCounts({
  required final int all,
  required final int draft,
  required final int published,
  required final int archived,
}) {
  factory ListingCounts.fromJson(Map<String, Object?> json) => ListingCounts(
    all: Json.integer(json, 'all'),
    draft: Json.integer(json, 'draft'),
    published: Json.integer(json, 'published'),
    archived: Json.integer(json, 'archived'),
  );

  int of(ListingView view) => switch (view) {
    ListingView.all => all,
    ListingView.published => published,
    ListingView.draft => draft,
    ListingView.archived => archived,
  };
}

class const ListingKpis({
  required final int published,
  required final int drafts,
  required final int leadsThisMonth,
  required final int leadsNew,
}) {
  factory ListingKpis.fromJson(Map<String, Object?> json) => ListingKpis(
    published: Json.integer(json, 'published'),
    drafts: Json.integer(json, 'drafts'),
    leadsThisMonth: Json.integer(json, 'leads_this_month'),
    leadsNew: Json.integer(json, 'leads_new'),
  );
}

enum ListingView(
  final String key,
  final String label,
  final ListingStatus? status,
) {
  all('all', 'Toutes', null),
  published('published', 'Publiées', ListingStatus.published),
  draft('draft', 'Brouillons', ListingStatus.draft),
  archived('archived', 'Archivées', ListingStatus.archived),
}

class const ListingsPage({
  required final List<ListingRow> rows,
  required final int page,
  required final int lastPage,
  required final int total,
  required final ListingCounts counts,
  required final ListingKpis kpis,
}) {
  factory ListingsPage.fromJson(Map<String, Object?> json) {
    final meta = Json.child(json, 'meta');
    return ListingsPage(
      rows: [
        for (final entry in Json.dataList(json, 'annonces'))
          ListingRow.fromJson(Json.object(entry, 'annonce')),
      ],
      page: Json.integer(meta, 'page'),
      lastPage: Json.integer(meta, 'last_page'),
      total: Json.integer(meta, 'total'),
      counts: ListingCounts.fromJson(Json.child(json, 'counts')),
      kpis: ListingKpis.fromJson(Json.child(json, 'kpis')),
    );
  }

  bool get hasMore => page < lastPage;
}
