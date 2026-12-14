<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Rent\Data\CalledMonthData;
use App\Modules\Rent\Data\OpenInstallmentData;
use App\Modules\Rent\Data\ReceivedAllocationData;
use App\Modules\Rent\Data\ReceivedPaymentData;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Enums\PaymentMethod;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Models\Payment;
use App\Modules\Rent\Models\PaymentAllocation;
use App\Modules\Rent\Support\Settlement;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

/**
 * Encaissements reçus et échéances ouvertes, en requêtes bornées ; suppose un contexte d'organisation. N'écrit rien.
 */
final readonly class ReceivedPayments
{
    public function __construct(private Settlement $reglement) {}

    /**
     * Les crédits de régularisation ne sont pas de l'argent reçu : ils sont exclus.
     *
     * @return list<ReceivedPaymentData>
     */
    public function between(CarbonImmutable $from, CarbonImmutable $to, Currency $devise): array
    {
        $paiements = Payment::query()->with('allocations')
            ->where('currency', $devise->getCode())
            ->where('method', '!=', PaymentMethod::ChargeCredit->value)
            ->where('received_on', '>=', $from->toDateString())
            ->where('received_on', '<', $to->addDay()->toDateString())
            ->orderBy('received_on')->orderBy('id')
            ->get();
        $ids = [];

        foreach ($paiements as $paiement) {
            foreach ($paiement->allocations as $imputation) {
                $ids[$imputation->installment_id] = true;
            }
        }

        $echeances = Installment::query()->whereIn('id', array_keys($ids))->get()->keyBy('id');
        $resultat = [];

        foreach ($paiements as $paiement) {
            $annule = $paiement->status === PaymentStatus::Cancelled;
            $retenues = $paiement->allocations->filter(fn (PaymentAllocation $a): bool => $annule || $a->reversed_at === null);
            $imputations = [];

            foreach ($retenues as $imputation) {
                $echeance = $echeances->get($imputation->installment_id);

                if ($echeance === null) {
                    continue;
                }

                $imputations[] = new ReceivedAllocationData(
                    $echeance->id,
                    $echeance->period_start->toDateString(),
                    $echeance->period_end->toDateString(),
                    $echeance->unit_id,
                    $echeance->mandate_id,
                    $echeance->mandant_party_id,
                    $imputation->amount,
                    $this->share($imputation->amount, $echeance->rent_amount, $echeance->total_amount),
                    $this->share($imputation->amount, $echeance->charges_amount, $echeance->total_amount),
                );
            }

            $resultat[] = new ReceivedPaymentData(
                $paiement->id, $paiement->lease_id, $paiement->party_id, $paiement->status, $paiement->method, $paiement->amount,
                $paiement->received_on->toDateString(), $paiement->reference, $paiement->ledger_entry_id, $paiement->provider_reference !== null,
                $paiement->cancelled_on?->toDateString(), $paiement->cancellation_reason, $imputations,
            );
        }

        return $resultat;
    }

    /**
     * Loyers appelés d'un mois (période commencée dans le mois) et ce qui en reste dû au grand livre.
     */
    public function calledForMonth(CarbonImmutable $mois, Currency $devise): CalledMonthData
    {
        $echeances = array_values(Installment::query()
            ->where('currency', $devise->getCode())
            ->whereNotIn('status', [InstallmentStatus::Cancelled->value, InstallmentStatus::Upcoming->value])
            ->where('period_start', '>=', $mois->startOfMonth()->toDateString())
            ->where('period_start', '<', $mois->startOfMonth()->addMonth()->toDateString())
            ->get()->all());
        $restes = $this->reglement->outstanding($echeances);
        $appele = new Money(0, $devise);
        $reste = new Money(0, $devise);
        $debiteurs = [];

        foreach ($echeances as $echeance) {
            $appele = $appele->add($echeance->total_amount);

            if ($restes[$echeance->id]->isPositive()) {
                $reste = $reste->add($restes[$echeance->id]);
                $debiteurs[$echeance->party_id ?? $echeance->lease_id] = true;
            }
        }

        return new CalledMonthData($appele, $reste, count($debiteurs));
    }

    /**
     * Dans l'ordre d'imputation de la saisie : le plus ancien d'abord.
     *
     * @return list<OpenInstallmentData>
     */
    public function openOf(string $leaseId): array
    {
        $echeances = array_values(Installment::query()
            ->where('lease_id', $leaseId)
            ->whereIn('status', array_map(fn (InstallmentStatus $s): string => $s->value, InstallmentStatus::open()))
            ->orderBy('due_date')->orderBy('period_start')->orderBy('id')
            ->get()->all());
        $restes = $this->reglement->outstanding($echeances);
        $ouvertes = [];

        foreach ($echeances as $echeance) {
            if ($restes[$echeance->id]->isPositive()) {
                $ouvertes[] = new OpenInstallmentData(
                    $echeance->id, $echeance->due_date->toDateString(), $echeance->period_start->toDateString(), $echeance->period_end->toDateString(),
                    $restes[$echeance->id], $echeance->rent_amount, $echeance->charges_amount, $echeance->total_amount,
                );
            }
        }

        return $ouvertes;
    }

    private function share(Money $impute, Money $composante, Money $total): Money
    {
        return $total->isPositive()
            ? $impute->multiply($composante->getAmount())->divide($total->getAmount())
            : new Money(0, $impute->getCurrency());
    }
}
