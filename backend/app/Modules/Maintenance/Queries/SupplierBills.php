<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Maintenance\Data\SupplierBillData;
use App\Modules\Maintenance\Enums\SupplierInvoiceStatus;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\SupplierInvoice;
use App\Modules\Maintenance\Support\Currencies;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class SupplierBills
{
    public function __construct(private CurrentOrganization $organisation, private LedgerReader $livre) {}

    /**
     * @return list<SupplierBillData>
     */
    public function all(): array
    {
        $this->organisation->id();
        $factures = SupplierInvoice::query()
            ->where('status', '<>', SupplierInvoiceStatus::Cancelled->value)
            ->get(['id', 'intervention_id', 'supplier_party_id', 'number', 'invoice_on', 'due_on', 'currency', 'total_gross']);

        if ($factures->isEmpty()) {
            return [];
        }

        $parDevise = [];

        foreach ($factures as $facture) {
            $parDevise[$facture->currency][] = $facture->id;
        }

        $restes = [];

        foreach ($parDevise as $devise => $ids) {
            $restes += $this->livre->supplierOutstandingMany($ids, Currencies::of($devise));
        }

        $interventions = Intervention::query()
            ->whereIn('id', $factures->pluck('intervention_id')->unique()->values()->all())
            ->get(['id', 'title', 'property_id', 'unit_id', 'mandant_party_id', 'nature_term_id'])
            ->keyBy('id');
        $resultat = [];

        foreach ($factures as $facture) {
            $intervention = $interventions->get($facture->intervention_id);

            if ($intervention === null) {
                continue;
            }

            $resultat[] = new SupplierBillData(
                $facture->id,
                $intervention->id,
                $intervention->title,
                $intervention->property_id,
                $intervention->unit_id,
                $intervention->mandant_party_id,
                $facture->supplier_party_id,
                $facture->number,
                $facture->invoice_on->toDateString(),
                $facture->due_on?->toDateString(),
                $intervention->nature_term_id,
                $facture->currency,
                (int) $facture->total_gross->getAmount(),
                isset($restes[$facture->id]) ? max(0, (int) $restes[$facture->id]->getAmount()) : 0,
            );
        }

        return $resultat;
    }
}
