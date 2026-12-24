/// Lectures lancées ensemble. `.wait` sur un enregistrement enveloppe l'échec
/// dans une `ParallelWaitError` (une Error) que `AsyncViewModel` ne traduit
/// pas : ici l'erreur remontée est celle de la lecture (ApiException).
extension ParallelReads2<A, B> on (Future<A>, Future<B>) {
  Future<(A, B)> get read async {
    $1.ignore();
    $2.ignore();
    return (await $1, await $2);
  }
}

extension ParallelReads3<A, B, C> on (Future<A>, Future<B>, Future<C>) {
  Future<(A, B, C)> get read async {
    $1.ignore();
    $2.ignore();
    $3.ignore();
    return (await $1, await $2, await $3);
  }
}

extension ParallelReads4<A, B, C, D>
    on (Future<A>, Future<B>, Future<C>, Future<D>) {
  Future<(A, B, C, D)> get read async {
    $1.ignore();
    $2.ignore();
    $3.ignore();
    $4.ignore();
    return (await $1, await $2, await $3, await $4);
  }
}
