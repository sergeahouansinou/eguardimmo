import '../../../../core/utils/formatters.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';

String publicPrice(ListingSummary listing) => Formatters.moneyCompact(
  listing.price.minor,
  currency: listing.price.currency,
);

String publicPriceUnit(ListingSummary listing) =>
    listing.priceUnit == PriceUnit.month ? '/ mois' : '/ nuit';

String publicPlaceName(ListingSummary listing) =>
    listing.city?.name ?? listing.neighbourhood ?? '';
