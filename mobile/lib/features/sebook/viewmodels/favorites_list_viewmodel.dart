import '../../../core/state/async_view_model.dart';
import '../models/listing.dart';
import '../models/listing_enums.dart';
import '../services/marketplace_service.dart';
import 'favorites_viewmodel.dart';

/// Un favori retiré : de quoi le remettre à sa place pendant le délai
/// d'annulation.
class const RemovedFavorite({
  required final ListingSummary listing,
  required final int index,
}) {}

/// Écran « Mes favoris » : tous les favoris du compte (le total affiché doit
/// rester exact), filtrés par durée côté application. Le retrait et la
/// restauration passent par [FavoritesViewModel] pour que les cœurs des
/// autres écrans restent à jour.
class FavoritesListViewModel(
  final MarketplaceService _service,
  final FavoritesViewModel _favorites, {
  super.logger,
}) extends AsyncViewModel<List<ListingSummary>> {
  ListingKind? _kind;
  RemovedFavorite? _lastRemoved;

  ListingKind? get kind => _kind;
  RemovedFavorite? get lastRemoved => _lastRemoved;

  List<ListingSummary> get all => state.dataOrNull ?? const [];

  List<ListingSummary> get visible => [
    for (final listing in all)
      if (_kind == null || listing.kind == _kind) listing,
  ];

  @override
  Future<List<ListingSummary>> fetch() => _service.favoriteListings();

  void selectKind(ListingKind? kind) {
    if (kind == _kind) return;
    _kind = kind;
    notifySafely();
  }

  /// Retire l'annonce tout de suite ; renvoie un message si le serveur
  /// refuse (l'annonce est alors remise en place).
  Future<String?> remove(ListingSummary listing) async {
    final current = all;
    final index = current.indexWhere((entry) => entry.ref == listing.ref);
    if (index < 0) return null;
    replaceData([...current]..removeAt(index));
    _lastRemoved = RemovedFavorite(listing: listing, index: index);
    notifySafely();
    final failure = await _toggle(listing.ref);
    if (failure != null) {
      _lastRemoved = null;
      _putBack(listing, index);
    }
    return failure;
  }

  /// « Annuler » : le favori retourne à sa place, le serveur est prévenu.
  Future<String?> restore() async {
    final removed = _lastRemoved;
    if (removed == null) return null;
    _lastRemoved = null;
    _putBack(removed.listing, removed.index);
    final failure = await _toggle(removed.listing.ref);
    if (failure != null) _drop(removed.listing.ref);
    return failure;
  }

  Future<String?> _toggle(String ref) async {
    if (_favorites.state.dataOrNull == null) await _favorites.load();
    return _favorites.toggle(ref);
  }

  void forgetRemoved() {
    if (_lastRemoved == null) return;
    _lastRemoved = null;
    notifySafely();
  }

  void _putBack(ListingSummary listing, int index) {
    final current = all;
    if (current.any((entry) => entry.ref == listing.ref)) return;
    replaceData([...current]..insert(index.clamp(0, current.length), listing));
  }

  void _drop(String ref) => replaceData([
    for (final entry in all)
      if (entry.ref != ref) entry,
  ]);
}
