<?php

declare(strict_types=1);

namespace App\Modules\Mandates\Queries;

use App\Modules\Mandates\Data\MandateDocumentData;
use App\Modules\Mandates\Data\MandateFeeTermData;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\Enums\TermChangeReason;
use App\Modules\Mandates\Models\Mandate;
use App\Modules\Mandates\Models\MandateDocument;
use App\Modules\Mandates\Models\MandateTerm;
use App\Modules\Mandates\Models\MandateUnit;
use Illuminate\Support\Str;

/**
 * Tous les mandats de l'organisation, brouillons et archivés compris, avec lots et barèmes : trois requêtes.
 */
final readonly class MandateRecords
{
    /**
     * @return list<MandateRecordData>
     */
    public function all(?string $mandantPartyId = null): array
    {
        if ($mandantPartyId !== null && ! Str::isUuid($mandantPartyId)) {
            return [];
        }

        $mandats = Mandate::query()
            ->when($mandantPartyId !== null, fn ($requete) => $requete->where('mandant_party_id', $mandantPartyId))
            ->orderBy('starts_on')->orderBy('id')
            ->get();

        if ($mandats->isEmpty()) {
            return [];
        }

        $ids = $mandats->modelKeys();
        $lots = MandateUnit::query()->whereIn('mandate_id', $ids)->orderBy('valid_from')->orderBy('id')->get()->groupBy('mandate_id');
        $termes = MandateTerm::query()->whereIn('mandate_id', $ids)->orderBy('valid_from')->orderBy('id')->get()->groupBy('mandate_id');

        return array_values($mandats->map(function (Mandate $m) use ($lots, $termes): MandateRecordData {
            $baremes = $termes->get($m->id) ?? collect();

            return new MandateRecordData(
                id: $m->id,
                reference: $m->reference,
                mandantPartyId: $m->mandant_party_id,
                status: $m->status,
                startsOn: $m->starts_on->toDateString(),
                endsOn: $m->ends_on->toDateString(),
                tacitRenewal: $m->tacit_renewal,
                noticeMonths: $m->notice_months,
                currency: $m->currency,
                signedOn: $m->signed_on?->toDateString(),
                signedFileId: $m->signed_file_id,
                noticeGivenOn: $m->notice_given_on?->toDateString(),
                isArchived: $m->archived_at !== null,
                units: array_values(($lots->get($m->id) ?? collect())->map(fn (MandateUnit $l): array => [
                    'unit_id' => $l->unit_id,
                    'valid_from' => $l->valid_from->toDateString(),
                    'valid_to' => $l->valid_to?->toDateString(),
                ])->all()),
                terms: array_values($baremes->map(fn (MandateTerm $t): MandateFeeTermData => new MandateFeeTermData(
                    $t->id,
                    $t->valid_from->toDateString(),
                    $t->valid_to?->toDateString(),
                    $t->fee_kind,
                    $t->fee_basis_points,
                    $t->fee_flat_amount === null ? null : (int) $t->fee_flat_amount->getAmount(),
                    $t->fee_base,
                    (int) $t->fee_minimum_amount->getAmount(),
                    $t->fee_tax_mode,
                    $t->payout_day,
                ))->all()),
                amendedOn: array_values($baremes->filter(fn (MandateTerm $t): bool => $t->reason === TermChangeReason::Amendment)
                    ->map(fn (MandateTerm $t): string => $t->valid_from->toDateString())->all()),
            );
        })->all());
    }

    /**
     * Pièces des mandats, de la plus récente à la plus ancienne.
     *
     * @param  list<string>  $mandateIds
     * @return list<MandateDocumentData>
     */
    public function documents(array $mandateIds): array
    {
        if ($mandateIds === []) {
            return [];
        }

        return array_values(MandateDocument::query()->whereIn('mandate_id', $mandateIds)->orderByDesc('id')->get()
            ->map(fn (MandateDocument $d): MandateDocumentData => new MandateDocumentData(
                $d->id,
                $d->mandate_id,
                $d->stored_file_id,
                $d->kind,
                (string) $d->created_at?->toDateString(),
                $d->shared_at !== null && $d->revoked_at === null,
            ))->all());
    }
}
