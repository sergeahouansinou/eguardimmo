<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\PublicApi;

use App\Modules\Mandates\Data\MandateFeeTermData;
use App\Modules\Mandates\Enums\FeeKind;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\OwnerFunds\Data\FeeSegmentData;
use App\Modules\OwnerFunds\Support\FeeCalculator;
use Money\Currency;

/**
 * Estimation de l'honoraire proportionnel porté par un encaissement. Le montant facturé reste calculé par mois (ADR 0031) :
 * forfait et minimum mensuels ne se répartissent pas sur un paiement. N'écrit rien.
 */
final readonly class PaymentFeeEstimator
{
    public function __construct(private MandateDirectory $mandats, private FeeCalculator $calcul) {}

    /**
     * @param  array<string, array{mandate_id: string, date: string, rent: int, charges: int}>  $parts  date Y-m-d, montants en unités mineures
     * @return array<string, int|null> honoraires TTC par clé ; null pour un forfait ou un barème inexploitable
     */
    public function estimate(array $parts, int $ratePcm, Currency $currency): array
    {
        if ($parts === []) {
            return [];
        }

        $baremes = [];

        foreach ($this->mandats->feeSchedules(max(array_column($parts, 'date'))) as $mandat) {
            $baremes[$mandat->mandateId] = $mandat->terms;
        }

        $honoraires = [];

        foreach ($parts as $cle => $part) {
            $bareme = null;

            foreach ($baremes[$part['mandate_id']] ?? [] as $candidat) {
                if ($candidat->validFrom <= $part['date'] && ($candidat->validTo === null || $part['date'] < $candidat->validTo)) {
                    $bareme = $candidat;
                }
            }

            $honoraires[$cle] = $bareme === null || $bareme->feeKind !== FeeKind::Percentage || $bareme->feeBase === null
                ? null
                : $this->calcul->compute([new FeeSegmentData($this->sansMinimum($bareme), $part['rent'], $part['charges'])], $ratePcm, $currency)->gross;
        }

        return $honoraires;
    }

    private function sansMinimum(MandateFeeTermData $bareme): MandateFeeTermData
    {
        return new MandateFeeTermData(
            $bareme->id, $bareme->validFrom, $bareme->validTo, $bareme->feeKind, $bareme->feeBasisPoints,
            $bareme->feeFlatAmount, $bareme->feeBase, 0, $bareme->feeTaxMode, $bareme->payoutDay,
        );
    }
}
