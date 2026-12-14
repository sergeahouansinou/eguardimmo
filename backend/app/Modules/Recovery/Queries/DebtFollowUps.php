<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\FollowUpData;
use App\Modules\Recovery\Enums\ActType;
use App\Modules\Recovery\Enums\CaseStatus;
use App\Modules\Recovery\Enums\NextStep;
use App\Modules\Recovery\Models\RecoveryAct;
use App\Modules\Recovery\Models\RecoveryCase;
use App\Modules\Recovery\Models\RecoveryReminder;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

final readonly class DebtFollowUps
{
    /**
     * Suivi de chaque ligne (dossier, relances, prochaine étape), en trois requêtes quel que soit le nombre de lignes. Seules
     * comptent les relances faites depuis la plus ancienne échéance encore due.
     *
     * @param  list<DebtLineData>  $lines
     * @return list<FollowUpData> dans l'ordre des lignes
     */
    public function of(array $lines, CarbonImmutable $asOf, bool $historical = false): array
    {
        if ($lines === []) {
            return [];
        }

        $baux = array_values(array_unique(array_map(fn (DebtLineData $l): string => $l->leaseId, $lines)));
        $lendemain = $asOf->addDay()->toDateString();
        $fermes = array_values(array_filter(array_map(fn (DebtLineData $l): ?string => $l->caseId, $lines)));
        $dossiers = RecoveryCase::query()
            ->whereIn('lease_id', $baux)
            ->where(function (Builder $q) use ($historical, $asOf, $lendemain, $fermes): void {
                if ($historical) {
                    $q->where('opened_on', '<', $lendemain)->where(fn (Builder $q) => $q->whereNull('closed_on')->orWhere('closed_on', '>', $asOf->toDateString()));
                } else {
                    $q->whereIn('status', array_map(fn (CaseStatus $s): string => $s->value, CaseStatus::active()));
                }

                if ($fermes !== []) {
                    $q->orWhereIn('id', $fermes);
                }
            })
            ->orderBy('id')
            ->get();
        $parBail = $dossiers->groupBy('lease_id');
        $actes = $dossiers->isEmpty() ? collect() : RecoveryAct::query()
            ->whereIn('case_id', $dossiers->modelKeys())
            ->where('performed_on', '<', $lendemain)
            ->orderByDesc('performed_on')->orderByDesc('id')
            ->get()
            ->groupBy('case_id');
        $relances = RecoveryReminder::query()
            ->whereIn('lease_id', $baux)
            ->where('reminded_on', '<', $lendemain)
            ->get()
            ->groupBy(fn (RecoveryReminder $r): string => $r->lease_id.'|'.$r->party_id);

        $suivis = [];

        foreach ($lines as $ligne) {
            $candidats = $parBail->get($ligne->leaseId);
            $dossier = $ligne->caseId !== null
                ? $dossiers->firstWhere('id', $ligne->caseId)
                : ($candidats?->first(fn (RecoveryCase $d): bool => $d->debtor_party_id === $ligne->partyId && $d->status->isActive())
                    ?? $candidats?->first(fn (RecoveryCase $d): bool => $d->status->isActive() || $historical));
            $carnet = $dossier === null ? null : $actes->get($dossier->id);
            $depuis = $ligne->oldestDueDate ?? '9999-12-31';
            $nombre = 0;
            $dernier = null;
            $tracees = [];

            foreach ($relances->get($ligne->leaseId.'|'.$ligne->partyId) ?? [] as $relance) {
                if ($relance->act_id !== null) {
                    $tracees[$relance->act_id] = true;
                }

                $jour = $relance->reminded_on->toDateString();

                if ($jour >= $depuis) {
                    $nombre++;
                    $dernier = max($dernier ?? '', $jour);
                }
            }

            $miseEnDemeure = false;
            $procedure = false;

            foreach ($carnet ?? [] as $acte) {
                $jour = $acte->performed_on->toDateString();
                $procedure = $procedure || $acte->type === ActType::Transmission || $acte->type === ActType::BailiffAction;

                if ($jour < $depuis) {
                    continue;
                }

                $miseEnDemeure = $miseEnDemeure || $acte->type === ActType::FormalNotice;

                if ($acte->type === ActType::Reminder && ! isset($tracees[$acte->id])) {
                    $nombre++;
                    $dernier = max($dernier ?? '', $jour);
                }
            }

            $acte = $carnet?->first();

            $suivis[] = new FollowUpData(
                $dossier?->id,
                $dossier?->number,
                $dossier?->status,
                $dossier?->closed_on?->toDateString(),
                $procedure,
                $acte?->type,
                $acte?->performed_on->toDateString(),
                $nombre,
                $dernier,
                $ligne->caseId !== null || $ligne->receivables === [] ? null : match (true) {
                    $procedure, $dossier?->status === CaseStatus::InPlan => NextStep::FollowUp,
                    $miseEnDemeure => NextStep::Transmission,
                    $nombre === 0 => NextStep::FirstReminder,
                    $nombre === 1 => NextStep::SecondReminder,
                    default => NextStep::FormalNotice,
                },
            );
        }

        return $suivis;
    }
}
