<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Enums\TaxCategory;
use App\Modules\Maintenance\Models\InterventionApproval;
use App\Modules\Maintenance\Models\InterventionFile;
use App\Modules\Maintenance\Models\InterventionQuote;
use App\Modules\Maintenance\Models\InterventionQuoteLine;
use App\Modules\Maintenance\Support\Committed;
use App\Modules\Maintenance\Support\Operators;
use App\Modules\Maintenance\Support\Settings;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Str;

/**
 * Ce qu'il faut pour soumettre un devis au mandant : devis, plafond, destinataire et prochain reversement. Lecture seule.
 */
final readonly class QuoteSubmission
{
    public function __construct(
        private Interventions $interventions,
        private Committed $engage,
        private Operators $operateurs,
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private UnitDirectory $lots,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $quoteId, CarbonImmutable $today): array
    {
        $devis = (Str::isUuid($quoteId) ? InterventionQuote::query()->with('lines')->whereKey($quoteId)->first() : null)
            ?? throw ErrorCode::QuoteNotFound->problem();
        $intervention = $this->interventions->get($devis->intervention_id);
        $personnes = $this->parties->findMany(array_values(array_filter([$devis->supplier_party_id, $intervention->mandant_party_id])));
        $lot = $intervention->unit_id === null ? null : $this->lots->find($intervention->unit_id);
        $couverture = $intervention->unit_id === null ? null : $this->mandats->coveringUnit($intervention->unit_id, $today);
        $mandat = $intervention->mandate_id === null ? null : ($this->mandats->findMany([$intervention->mandate_id])[$intervention->mandate_id] ?? null);
        $accord = InterventionApproval::query()->where('quote_id', $devis->id)->orderByDesc('id')->first();
        $piece = InterventionFile::query()->where('intervention_id', $intervention->id)->where('stored_file_id', $devis->stored_file_id)->first();
        $cumul = $this->engage->acceptedGross($intervention->id, $devis->id) + (int) $devis->total_gross->getAmount();
        $plafond = $intervention->ceiling_amount === null ? null : (int) $intervention->ceiling_amount->getAmount();
        $devise = $devis->currency;
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $partie = fn (?string $id): ?array => $id === null || ! isset($personnes[$id]) ? null : ['id' => $id, 'name' => $personnes[$id]->displayName, 'kind' => $personnes[$id]->kind->value];
        $ttc = $this->grossByPosition($devis->lines);
        $versement = $couverture === null || $couverture->mandateId !== $intervention->mandate_id ? null : $today->setDay($couverture->payoutDay);

        return [
            'quote' => [
                'id' => $devis->id,
                'reference' => $devis->reference,
                'status' => $devis->status->value,
                'kind' => $devis->kind->value,
                'issued_on' => $devis->issued_on->toDateString(),
                'valid_until' => $devis->valid_until?->toDateString(),
                'message' => $devis->message,
                'lock_version' => $devis->lock_version,
                'file_id' => $piece?->id,
                'lines' => array_values($devis->lines->map(fn (InterventionQuoteLine $l): array => [
                    'position' => $l->position,
                    'label' => $l->label,
                    'quantity_milli' => $l->quantity_milli,
                    'unit' => $l->unit,
                    'unit_price' => $m($l->unit_price),
                    'net_amount' => $m($l->net_amount),
                    'tax_rate_pcm' => $l->tax_rate_pcm,
                    'gross_amount' => $m($ttc[$l->position]),
                ])->all()),
                'total_net' => $m((int) $devis->total_net->getAmount()),
                'total_tax' => $m((int) $devis->total_tax->getAmount()),
                'total_gross' => $m((int) $devis->total_gross->getAmount()),
            ],
            'supplier' => $partie($devis->supplier_party_id),
            'intervention' => [
                'id' => $intervention->id,
                'reference' => $intervention->reference,
                'title' => $intervention->title,
                'priority' => $intervention->priority->value,
                'status' => $intervention->status->value,
                'responsibility' => $intervention->responsibility->value,
                'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName],
            ],
            'mandate' => $mandat === null ? null : ['id' => $mandat->id, 'reference' => $mandat->reference],
            'mandant' => $partie($intervention->mandant_party_id),
            'ceiling' => [
                'amount' => $plafond === null ? null : $m($plafond),
                'committed_with_quote' => $m($cumul),
                'exceeded_by' => $plafond === null || $cumul <= $plafond ? null : $m($cumul - $plafond),
                'requires_approval' => $this->engage->needsApproval($intervention, $cumul, $this->operateurs->isIndividualOrganization()),
            ],
            'approval' => $accord === null ? null : [
                'id' => $accord->id,
                'status' => $accord->status->value,
                'requested_at' => $accord->requested_at->toIso8601String(),
                'decide_before' => $accord->decide_before->toIso8601String(),
            ],
            'response_deadline_hours' => Settings::approvalDeadlineHours(),
            'next_payout_on' => $versement === null ? null : ($versement->lessThan($today) ? $versement->addMonthNoOverflow() : $versement)->toDateString(),
        ];
    }

    /**
     * La taxe est calculée par taux sur la somme des bases (`Pricing`) : les centimes vont aux plus forts restes, pour que les
     * lignes TTC totalisent le TTC du devis.
     *
     * @param  Collection<int, InterventionQuoteLine>  $lignes
     * @return array<int, int> TTC par position
     */
    private function grossByPosition(Collection $lignes): array
    {
        $ttc = [];

        foreach ($lignes->groupBy(fn (InterventionQuoteLine $l): string => $l->tax_category->value.'|'.$l->tax_rate_pcm) as $groupe) {
            $taux = $groupe->first()?->tax_category === TaxCategory::Standard ? $groupe->first()->tax_rate_pcm : 0;
            $reste = intdiv((int) $groupe->sum('net_amount') * $taux + 50000, 100000);

            foreach ($groupe as $l) {
                $taxe = intdiv($l->net_amount * $taux, 100000);
                $ttc[$l->position] = $l->net_amount + $taxe;
                $reste -= $taxe;
            }

            foreach ($groupe->sortByDesc(fn (InterventionQuoteLine $l): int => ($l->net_amount * $taux) % 100000)->take($reste) as $l) {
                $ttc[$l->position]++;
            }
        }

        return $ttc;
    }
}
