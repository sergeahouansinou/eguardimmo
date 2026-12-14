<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Rent\Enums\AdjustmentStatus;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Models\Payment;
use App\Modules\Rent\Models\PaymentAllocation;
use App\Modules\Rent\Models\RentAdjustment;

final class AdjustmentEffects
{
    private const int LOT = 500;

    /**
     * @param  list<string>  $statementIds
     * @return list<string> décomptes qui ont une ligne de régularisation ou un crédit
     */
    public function ofStatements(array $statementIds): array
    {
        $trouves = [];

        foreach (array_chunk($statementIds, self::LOT) as $lot) {
            foreach (RentAdjustment::query()->where('source_type', 'charge_statement')->whereIn('source_id', $lot)->pluck('source_id') as $id) {
                $trouves[(string) $id] = true;
            }

            $cles = array_map(fn (string $id): string => "charges:statement:{$id}:credit", $lot);

            foreach (Payment::query()->whereIn('idempotency_key', $cles)->pluck('idempotency_key') as $cle) {
                $trouves[explode(':', (string) $cle)[2]] = true;
            }
        }

        return array_keys($trouves);
    }

    /**
     * Décomptes soldés dans le compte du locataire : toutes leurs lignes sont sur des échéances payées, ou leur crédit est
     * entièrement imputé.
     *
     * @param  list<string>  $statementIds
     * @return list<string>
     */
    public function settled(array $statementIds): array
    {
        $soldes = [];

        foreach (array_chunk($statementIds, self::LOT) as $lot) {
            $lignes = RentAdjustment::query()->where('source_type', 'charge_statement')->whereIn('source_id', $lot)
                ->where('status', '!=', AdjustmentStatus::Cancelled->value)->get(['source_id', 'installment_id']);
            $payees = array_flip(Installment::query()->whereIn('id', $lignes->pluck('installment_id')->filter()->values()->all())
                ->where('status', InstallmentStatus::Paid->value)->pluck('id')->all());

            foreach ($lignes->groupBy('source_id') as $source => $groupe) {
                if ($groupe->every(fn (RentAdjustment $l): bool => $l->installment_id !== null && isset($payees[$l->installment_id]))) {
                    $soldes[] = (string) $source;
                }
            }

            $cles = array_map(fn (string $id): string => "charges:statement:{$id}:credit", $lot);
            $credits = Payment::query()->whereIn('idempotency_key', $cles)->where('status', PaymentStatus::Recorded->value)->get();
            $imputes = [];

            foreach (PaymentAllocation::query()->whereIn('payment_id', $credits->pluck('id')->all())->whereNull('reversed_at')->get() as $imputation) {
                $imputes[$imputation->payment_id] = ($imputes[$imputation->payment_id] ?? 0) + (int) $imputation->amount->getAmount();
            }

            foreach ($credits as $credit) {
                if (($imputes[$credit->id] ?? 0) >= (int) $credit->amount->getAmount()) {
                    $soldes[] = explode(':', $credit->idempotency_key)[2];
                }
            }
        }

        return $soldes;
    }
}
