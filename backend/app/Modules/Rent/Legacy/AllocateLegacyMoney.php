<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Support\Advances;
use App\Modules\Rent\Support\Settlement;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Money\Money;

/**
 * Imputations reprises : mêmes règles que l'encaissement courant, datées de l'événement d'origine, sans événement ni quittance.
 */
final readonly class AllocateLegacyMoney
{
    public function __construct(
        private Advances $avances,
        private Settlement $reglement,
    ) {}

    public function record(string $paymentId, Installment $echeance, Money $part, Money $resteDu, string $entryId, CarbonImmutable $date): void
    {
        $moment = $date->format('Y-m-d H:i:s.u');

        DB::table('rent_payment_allocations')->insert([
            'id' => (string) Str::uuid7($date),
            'organization_id' => $echeance->organization_id,
            'payment_id' => $paymentId,
            'installment_id' => $echeance->id,
            'amount' => (int) $part->getAmount(),
            'currency' => $echeance->currency,
            'ledger_entry_id' => $entryId,
            'created_at' => $moment,
            'updated_at' => $moment,
        ]);

        $statut = $resteDu->subtract($part)->isPositive() ? InstallmentStatus::PartiallyPaid : InstallmentStatus::Paid;

        DB::table('installments')->where('id', $echeance->id)->update(['status' => $statut->value]);
    }

    /**
     * Trop-perçus déjà repris imputés sur l'échéance qui vient d'être appelée, comme à tout appel de loyer.
     */
    public function advances(Installment $echeance, int $legacyReceiptId, CarbonImmutable $date): void
    {
        $reste = $echeance->total_amount;

        foreach ($this->avances->available($echeance->lease_id, $reste->getCurrency()) as $rang => $avance) {
            if (! $reste->isPositive()) {
                return;
            }

            $part = $avance['remaining']->lessThan($reste) ? $avance['remaining'] : $reste;
            $ecriture = $this->reglement->postAdvanceApplication($echeance, $avance['payment']->id, $part, $date, "legacy:advance:{$legacyReceiptId}:{$rang}");

            $this->record($avance['payment']->id, $echeance, $part, $reste, $ecriture->id, $date);
            $reste = $reste->subtract($part);
        }
    }
}
