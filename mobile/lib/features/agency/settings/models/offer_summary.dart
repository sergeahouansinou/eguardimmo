import '../../subscription/models/billing_subscription.dart';

/// Ce que dit le serveur d'un point d'entrée : trouvé, absent ou impossible à
/// vérifier (panne), sans jamais confondre les deux derniers.
sealed class const Lookup<T>();

final class const Found<T>(final T value) extends Lookup<T>;

final class const Absent<T>() extends Lookup<T>;

final class const Unavailable<T>() extends Lookup<T>;

/// Les deux lignes « Propriété et offre » du hub.
class const OfferSummary({
  required final Lookup<String> owner,
  required final Lookup<BillingSubscription> subscription,
});
