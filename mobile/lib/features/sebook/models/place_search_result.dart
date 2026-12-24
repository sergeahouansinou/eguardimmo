import 'place.dart';

/// Issue de l'écran de recherche d'un lieu.
sealed class const PlaceSearchResult() {}

final class const ChosenPlace(final Place place) extends PlaceSearchResult {}

final class const AroundMe() extends PlaceSearchResult {}
