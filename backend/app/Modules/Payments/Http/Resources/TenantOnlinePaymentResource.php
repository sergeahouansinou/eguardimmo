<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Resources;

use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Http\Support\ApiShapes;
use App\Modules\Payments\Models\OnlinePayment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin OnlinePayment
 */
final class TenantOnlinePaymentResource extends JsonResource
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
            'presentation' => $this->checkout_url !== null ? 'redirect' : 'sheet',
            'redirect_url' => $this->status->isLive() ? $this->checkout_url : null,
            ...$this->sheet(),
            'failure_code' => $this->failure_code,
            'created_at' => $this->created_at->toIso8601String(),
            'confirmed_at' => $this->confirmed_at?->toIso8601String(),
        ];
    }

    /**
     * Ce qu'il faut au SDK mobile pour ouvrir la fenêtre de paiement du PSP sur le compte de l'organisation, tant que l'intention vit ;
     * seul le payeur lit cette ressource.
     *
     * @return array{client_secret: string|null, publishable_key: string|null, account: string|null}
     */
    private function sheet(): array
    {
        $ouverte = $this->status === OnlinePaymentStatus::Pending && $this->client_secret !== null;
        $cle = config('payments.providers.'.$this->provider.'.publishable_key');

        return [
            'client_secret' => $ouverte ? $this->client_secret : null,
            'publishable_key' => $ouverte && is_string($cle) ? $cle : null,
            'account' => $ouverte ? $this->provider_account_id : null,
        ];
    }
}
