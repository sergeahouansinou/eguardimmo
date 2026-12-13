<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Resources\Organization;

use App\Modules\Subscriptions\Models\PlanEntitlement;
use App\Modules\Subscriptions\Models\PlanVersion;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property PlanVersion $resource
 */
final class BillingPlanResource extends JsonResource
{
    public function __construct(PlanVersion $version, private readonly string $currency)
    {
        parent::__construct($version);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $prix = $this->resource->prices->firstWhere('currency', $this->currency);

        return [
            'code' => $this->resource->plan->code,
            'name' => $this->resource->plan->name,
            'monthly' => $prix === null ? null : ['amount' => $prix->monthly_amount, 'currency' => $prix->currency],
            'yearly' => $prix === null ? null : ['amount' => $prix->yearly_amount, 'currency' => $prix->currency],
            'tax_behavior' => 'exclusive',
            'entitlements' => $this->resource->entitlements
                ->map(fn (PlanEntitlement $d): array => ['feature' => $d->feature_key, 'enabled' => $d->enabled, 'limit' => $d->limit_value])
                ->values()->all(),
        ];
    }
}
