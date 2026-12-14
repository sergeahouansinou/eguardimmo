<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Modules\Mandates\Data\MandateFeeTermData;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\Enums\MandateStatus;
use App\Modules\Reporting\Queries\Cards\AgencyAlertsCard;
use Carbon\CarbonImmutable;

/**
 * Situation d'un mandat à une date, telle que les écrans de l'agence la présentent.
 */
final class MandateState
{
    public const array RUNNING = ['active', 'to_renew', 'suspended', 'notice'];

    /**
     * `active`, `to_renew`, `suspended`, `notice` (résiliation en cours), `draft` ou `ended`.
     */
    public static function of(MandateRecordData $mandat, CarbonImmutable $jour): string
    {
        $aujourdhui = $jour->toDateString();

        return match (true) {
            $mandat->isArchived => 'ended',
            $mandat->status === MandateStatus::Draft => 'draft',
            $mandat->status === MandateStatus::Expired => 'ended',
            $mandat->status === MandateStatus::Terminated => $mandat->endsOn > $aujourdhui ? 'notice' : 'ended',
            $mandat->status === MandateStatus::Suspended => 'suspended',
            $mandat->endsOn >= $aujourdhui && $mandat->endsOn <= $jour->addDays(AgencyAlertsCard::RENEWAL_DAYS)->toDateString() => 'to_renew',
            default => 'active',
        };
    }

    public static function isRunning(MandateRecordData $mandat, CarbonImmutable $jour): bool
    {
        return in_array(self::of($mandat, $jour), self::RUNNING, true);
    }

    public static function endDate(MandateRecordData $mandat): string
    {
        return CarbonImmutable::parse($mandat->endsOn)->subDay()->toDateString();
    }

    /**
     * @return list<string> lots dont la ligne n'est pas close à cette date
     */
    public static function unitIds(MandateRecordData $mandat, CarbonImmutable $jour): array
    {
        $aujourdhui = $jour->toDateString();
        $ids = [];

        foreach ($mandat->units as $ligne) {
            if ($ligne['valid_to'] === null || $ligne['valid_to'] > $aujourdhui) {
                $ids[$ligne['unit_id']] = true;
            }
        }

        return array_keys($ids);
    }

    /**
     * Barème du jour ; à défaut le premier à venir, sinon le dernier échu.
     */
    public static function term(MandateRecordData $mandat, CarbonImmutable $jour): ?MandateFeeTermData
    {
        $aujourdhui = $jour->toDateString();

        foreach ($mandat->terms as $bareme) {
            if ($bareme->validTo === null || $bareme->validTo > $aujourdhui) {
                return $bareme;
            }
        }

        return $mandat->terms === [] ? null : $mandat->terms[count($mandat->terms) - 1];
    }

    /**
     * @return array{kind: string, basis_points: int|null, flat_amount: array{amount: int, currency: string}|null, base: string|null, tax_mode: string}|null
     */
    public static function fee(MandateRecordData $mandat, CarbonImmutable $jour): ?array
    {
        $bareme = self::term($mandat, $jour);

        return $bareme === null ? null : [
            'kind' => $bareme->feeKind->value,
            'basis_points' => $bareme->feeBasisPoints,
            'flat_amount' => $bareme->feeFlatAmount === null ? null : ['amount' => $bareme->feeFlatAmount, 'currency' => $mandat->currency],
            'base' => $bareme->feeBase?->value,
            'tax_mode' => $bareme->feeTaxMode->value,
        ];
    }

    /**
     * Prochaine date de reversement à partir de `$depuis` inclus, au jour du mois convenu.
     */
    public static function nextPayout(int $jourDuMois, CarbonImmutable $depuis): string
    {
        $ceMois = $depuis->startOfMonth()->addDays(min($jourDuMois, $depuis->daysInMonth) - 1);

        if ($ceMois->toDateString() >= $depuis->toDateString()) {
            return $ceMois->toDateString();
        }

        $suivant = $depuis->startOfMonth()->addMonthNoOverflow();

        return $suivant->addDays(min($jourDuMois, $suivant->daysInMonth) - 1)->toDateString();
    }
}
