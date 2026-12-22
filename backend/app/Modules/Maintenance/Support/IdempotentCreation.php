<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Modules\Maintenance\Enums\ErrorCode;
use Closure;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Database\Eloquent\SoftDeletingScope;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

/**
 * Création rejouable par clé d'idempotence : même clé et même empreinte, même ressource ; même clé et autre contenu, 409.
 * Le modèle porte `idempotency_key` (unique par organisation) et `request_hash`.
 */
final class IdempotentCreation
{
    /**
     * @template T of Model
     *
     * @param  class-string<T>  $modele
     * @param  Closure(): T  $creer
     * @return array{0: T, 1: bool} la ressource et « rejouée »
     */
    public function run(string $modele, string $cle, string $empreinte, Closure $creer): array
    {
        try {
            return DB::transaction(function () use ($modele, $cle, $empreinte, $creer): array {
                $existante = $this->find($modele, $cle);

                return $existante === null ? [$creer(), false] : [$this->replay($existante, $empreinte), true];
            });
        } catch (UniqueConstraintViolationException $erreur) {
            $existante = $this->find($modele, $cle) ?? throw $erreur;

            return [$this->replay($existante, $empreinte), true];
        }
    }

    /**
     * @template T of Model
     *
     * @param  class-string<T>  $modele
     * @return T|null
     */
    private function find(string $modele, string $cle): ?Model
    {
        $requete = in_array(SoftDeletes::class, class_uses_recursive($modele), true)
            ? (new $modele)->newQueryWithoutScope(SoftDeletingScope::class)
            : $modele::query();

        return $requete->where('idempotency_key', $cle)->first();
    }

    /**
     * @template T of Model
     *
     * @param  T  $existante
     * @return T
     */
    private function replay(Model $existante, string $empreinte): Model
    {
        $hash = $existante->getAttribute('request_hash');

        if (! is_string($hash) || ! hash_equals($hash, $empreinte) || (method_exists($existante, 'trashed') && $existante->trashed())) {
            throw ErrorCode::IdempotencyKeyReused->problem();
        }

        return $existante;
    }
}
