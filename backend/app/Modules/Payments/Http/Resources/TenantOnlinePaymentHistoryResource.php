<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Resources;

use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Http\Support\ApiShapes;
use App\Modules\Payments\Models\OnlinePayment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Ligne d'historique du payeur : jamais la clé de la fenêtre de paiement ni l'adresse de la page hébergée.
 *
 * @mixin OnlinePayment
 */
final class TenantOnlinePaymentHistoryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'lease_id' => $this->lease_id,
            'status' => $this->status->value,
            'method' => $this->method->value,
            'amount' => ApiShapes::money($this->amount),
            'installment_ids' => $this->installment_ids,
            'failure_code' => $this->failure_code,
            'cancellable' => $this->status === OnlinePaymentStatus::Pending,
            'created_at' => $this->created_at->toIso8601String(),
            'confirmed_at' => $this->confirmed_at?->toIso8601String(),
        ];
    }
}
