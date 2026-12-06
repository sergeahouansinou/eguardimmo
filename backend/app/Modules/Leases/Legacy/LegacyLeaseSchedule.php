<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use stdClass;

/**
 * Ce que les autres lignes de l'ancienne table disent d'un bail : son successeur et les entrées sur le même lot.
 */
final readonly class LegacyLeaseSchedule
{
    /**
     * @param  array<int, string>  $renewals  début du bail successeur, par identifiant du bail renouvelé
     * @param  array<string, array<int, string>>  $entries  débuts par lot, puis par identifiant de bail
     */
    private function __construct(
        private array $renewals,
        private array $entries,
    ) {}

    /**
     * @param  iterable<stdClass>  $lignes
     */
    public static function of(iterable $lignes): self
    {
        $successeurs = [];
        $entrees = [];

        foreach ($lignes as $ligne) {
            $debut = LegacyValues::date($ligne->start_date ?? $ligne->enter_date);

            if ($debut === null || $ligne->deleted_at !== null) {
                continue;
            }

            if ($ligne->renewed_from_id !== null) {
                $successeurs[(int) $ligne->renewed_from_id] = $debut;
            }

            $entrees[self::unitKey($ligne)][(int) $ligne->id] = $debut;
        }

        return new self($successeurs, $entrees);
    }

    public function renewalStart(int $leaseId): ?string
    {
        return $this->renewals[$leaseId] ?? null;
    }

    public function someoneElseStartsOn(stdClass $ligne, string $day): bool
    {
        $autres = $this->entries[self::unitKey($ligne)] ?? [];
        unset($autres[(int) $ligne->id]);

        return in_array($day, $autres, true);
    }

    private static function unitKey(stdClass $ligne): string
    {
        return $ligne->announce_unit_id !== null ? 'u'.$ligne->announce_unit_id : 'a'.$ligne->announce_id;
    }
}
