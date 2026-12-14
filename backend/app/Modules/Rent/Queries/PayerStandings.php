<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Rent\Data\PayerStandingData;
use App\Modules\Rent\Enums\InstallmentKind;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Enums\PaymentMethod;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Models\Payment;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Money\Money;

final readonly class PayerStandings
{
    public function __construct(private CurrentOrganization $organisation) {}

    /**
     * Une échéance échue est « à l'heure » si elle est soldée par des encaissements reçus au plus tard le jour d'échéance ;
     * soldée sans imputation (reprise), elle n'entre pas dans le calcul. `$since` ne compte que les échéances depuis ce jour.
     *
     * @param  list<string>  $leaseIds
     * @return array<string, PayerStandingData>
     */
    public function of(array $leaseIds, CarbonImmutable $today, ?CarbonImmutable $since = null): array
    {
        $this->organisation->id();

        if ($leaseIds === []) {
            return [];
        }

        $jour = $today->toDateString();
        $echeances = Installment::query()
            ->with('allocations.payment')
            ->whereIn('lease_id', $leaseIds)
            ->where('status', '!=', InstallmentStatus::Cancelled->value)
            ->orderBy('due_date')->orderBy('id')
            ->get()
            ->groupBy('lease_id');
        $encaissements = Payment::query()
            ->whereIn('lease_id', $leaseIds)
            ->where('status', PaymentStatus::Recorded->value)
            ->where('method', '!=', PaymentMethod::ChargeCredit->value)
            ->where('received_on', '<', $today->addDay()->toDateString())
            ->orderByDesc('received_on')->orderByDesc('id')
            ->get()
            ->groupBy('lease_id');
        $positions = [];

        foreach ($leaseIds as $bail) {
            $dernier = $encaissements->get($bail)?->first();
            $prochaine = null;
            $appelee = null;
            $alHeure = 0;
            $echues = 0;

            foreach ($echeances->get($bail) ?? [] as $echeance) {
                $echoit = $echeance->due_date->toDateString();

                if ($prochaine === null && $echoit >= $jour && $echeance->status !== InstallmentStatus::Paid) {
                    $prochaine = $echeance;
                }

                if ($echeance->issued_on === null) {
                    continue;
                }

                if ($echeance->kind === InstallmentKind::Periodic && ($appelee === null || $echeance->period_start->greaterThan($appelee->period_start))) {
                    $appelee = $echeance;
                }

                if ($echoit >= $jour || ($since !== null && $echoit < $since->toDateString())) {
                    continue;
                }

                if ($echeance->status !== InstallmentStatus::Paid) {
                    $echues++;

                    continue;
                }

                $soldeeLe = null;

                foreach ($echeance->allocations as $imputation) {
                    $soldeeLe = max($soldeeLe ?? '', $imputation->payment->received_on->toDateString());
                }

                if ($soldeeLe !== null) {
                    $echues++;
                    $alHeure += $soldeeLe <= $echoit ? 1 : 0;
                }
            }

            $positions[$bail] = new PayerStandingData(
                $dernier?->amount,
                $dernier?->received_on->toDateString(),
                $dernier?->method,
                $prochaine?->due_date->toDateString(),
                $prochaine?->total_amount,
                $alHeure,
                $echues,
                $appelee?->rent_amount,
                $appelee?->charges_amount,
            );
        }

        return $positions;
    }

    /**
     * @param  list<string>  $installmentIds
     * @return array<string, array{rent: Money, charges: Money}>
     */
    public function components(array $installmentIds): array
    {
        $this->organisation->id();
        $parts = [];

        foreach (array_chunk($installmentIds, 500) as $lot) {
            foreach (Installment::query()->whereIn('id', $lot)->get() as $echeance) {
                $parts[$echeance->id] = ['rent' => $echeance->rent_amount, 'charges' => $echeance->charges_amount];
            }
        }

        return $parts;
    }
}
