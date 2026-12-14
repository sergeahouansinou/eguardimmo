<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Resources\Organization;

use App\Modules\Subscriptions\Models\Subscription;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property Subscription $resource
 */
final class SubscriptionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $plan = $this->resource->planVersion->plan;

        return [
            'plan' => ['code' => $plan->code, 'name' => $plan->name],
            'status' => $this->resource->status->value,
            'trial_ends_at' => $this->resource->trial_ends_at?->toIso8601String(),
            'current_period_start' => $this->resource->current_period_start?->toIso8601String(),
            'current_period_end' => $this->resource->current_period_end?->toIso8601String(),
            'currency' => $this->resource->currency,
            'billing_interval' => $this->resource->billing_interval?->value,
            'cancel_at_period_end' => $this->resource->cancel_at_period_end,
            'paid' => $this->resource->isPaid(),
        ];
    }
}
