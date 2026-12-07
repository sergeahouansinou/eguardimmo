<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Resources;

use App\Modules\Payments\Data\PaymentOptionsData;
use App\Modules\Payments\Http\Support\ApiShapes;
use App\Modules\Payments\Models\OnlinePayment;
use App\Modules\Rent\Data\PayableInstallmentData;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin PaymentOptionsData
 */
final class TenantPaymentOptionsResource extends JsonResource
{
    /**
     * @param  Collection<int, OnlinePayment>  $inProgress
     */
    public function __construct(PaymentOptionsData $options, private readonly Collection $inProgress)
    {
        parent::__construct($options);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'available' => $this->available(),
            'unavailable_reason' => $this->unavailableReason,
            'methods' => $this->methods,
            'installments' => array_map(fn (PayableInstallmentData $e): array => [
                'id' => $e->installmentId,
                'due_date' => $e->dueDate,
                'remaining' => ApiShapes::money($e->outstanding),
            ], $this->installments),
            'total' => $this->total === null ? null : ApiShapes::money($this->total),
            'in_progress' => TenantOnlinePaymentResource::collection($this->inProgress)->resolve($request),
        ];
    }
}
