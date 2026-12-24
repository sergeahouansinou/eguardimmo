<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Support;

use App\Modules\Inspections\Enums\SignatoryOutcome;

/**
 * Les signataires enregistrés avant la saisie dans l'application n'ont pas de `outcome` : ils ont signé.
 */
final class Signatories
{
    /**
     * @param  list<array<string, mixed>>  $brut
     * @return list<array{name: string, capacity: string, date: string, outcome: string, refusal_reason: string|null}>
     */
    public static function normalized(array $brut): array
    {
        return array_map(fn (array $s): array => [
            'name' => (string) $s['name'],
            'capacity' => (string) $s['capacity'],
            'date' => (string) $s['date'],
            'outcome' => (string) ($s['outcome'] ?? SignatoryOutcome::Signed->value),
            'refusal_reason' => isset($s['refusal_reason']) ? (string) $s['refusal_reason'] : null,
        ], $brut);
    }

    /**
     * @param  list<array<string, mixed>>  $brut
     */
    public static function signedCount(array $brut): int
    {
        return count(self::signed($brut));
    }

    /**
     * Ce que lit le locataire : ceux qui ont signé, sans motif de refus.
     *
     * @param  list<array<string, mixed>>  $brut
     * @return list<array{name: string, capacity: string, date: string}>
     */
    public static function forTenant(array $brut): array
    {
        return array_map(fn (array $s): array => ['name' => $s['name'], 'capacity' => $s['capacity'], 'date' => $s['date']], self::signed($brut));
    }

    /**
     * @param  list<array<string, mixed>>  $brut
     * @return list<array{name: string, capacity: string, date: string, outcome: string, refusal_reason: string|null}>
     */
    private static function signed(array $brut): array
    {
        return array_values(array_filter(self::normalized($brut), fn (array $s): bool => $s['outcome'] === SignatoryOutcome::Signed->value));
    }
}
