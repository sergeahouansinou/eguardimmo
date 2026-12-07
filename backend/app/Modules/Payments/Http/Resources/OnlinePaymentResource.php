<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Resources;

use App\Modules\Payments\Http\Support\ApiShapes;
use App\Modules\Payments\Models\OnlinePayment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin OnlinePayment
 */
final class OnlinePaymentResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'lease_id' => $this->lease_id,
            'party_id' => $this->party_id,
            'status' => $this->status->value,
            'method' => $this->method->value,
            'amount' => ApiShapes::money($this->amount),
            'installment_ids' => $this->installment_ids,
            'provider' => $this->provider,
            'provider_reference' => $this->provider_reference,
            'failure_code' => $this->failure_code,
            'created_by_user_id' => $this->created_by_user_id,
            'created_at' => $this->created_at->toIso8601String(),
            'confirmed_at' => $this->confirmed_at?->toIso8601String(),
            'provider_fee' => $this->provider_fee === null ? null : ApiShapes::money($this->provider_fee),
            'application_fee' => $this->application_fee === null ? null : ApiShapes::money($this->application_fee),
            'net_amount' => $this->net_amount === null ? null : ApiShapes::money($this->net_amount),
            'fees_recorded_at' => $this->fees_recorded_at?->toIso8601String(),
        ];
    }
}
