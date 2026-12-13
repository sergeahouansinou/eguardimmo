<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Resources\Organization;

use App\Modules\Subscriptions\Data\BillingInvoiceData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property BillingInvoiceData $resource
 */
final class BillingInvoiceResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->resource->id,
            'number' => $this->resource->number,
            'issued_at' => $this->resource->issuedAt->toIso8601String(),
            'total' => $this->money($this->resource->total),
            'tax' => $this->money($this->resource->tax),
            'status' => $this->resource->status,
            'pdf_url' => $this->resource->pdfUrl,
            'hosted_url' => $this->resource->hostedUrl,
        ];
    }

    /**
     * @return array{amount: int, currency: string}
     */
    private function money(Money $montant): array
    {
        return ['amount' => (int) $montant->getAmount(), 'currency' => $montant->getCurrency()->getCode()];
    }
}
