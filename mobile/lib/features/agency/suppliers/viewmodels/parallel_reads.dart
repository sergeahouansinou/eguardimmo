/// Deux lectures lancées ensemble. L'erreur remontée est celle de la lecture
/// elle-même (ApiException), jamais un `ParallelWaitError` que les
/// view-models ne savent pas traduire en message.
Future<(A, B)> readBoth<A, B>(Future<A> first, Future<B> second) async {
  first.ignore();
  second.ignore();
  final a = await first;
  final b = await second;
  return (a, b);
}
