<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Queries;

use App\Modules\Subscriptions\Data\BillingPriceData;
use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Enums\PlanVersionStatus;
use App\Modules\Subscriptions\Models\PlanVersion;
use Illuminate\Support\Collection;

final class PurchasablePlans
{
    /**
     * Dernière version publiée de chaque plan, avec ses prix et ses droits, du moins cher au plus cher dans `$currency`.
     *
     * @return Collection<int, PlanVersion>
     */
    public function forCurrency(string $currency): Collection
    {
        return PlanVersion::query()
            ->with(['plan', 'prices', 'entitlements'])
            ->where('status', PlanVersionStatus::Published)
            ->get()
            ->groupBy('plan_id')
            ->map(fn (Collection $versions): PlanVersion => $versions->sortByDesc('version')->firstOrFail())
            ->filter(fn (PlanVersion $v): bool => $v->public_signup)
            ->filter(fn (PlanVersion $v): bool => $v->prices->contains('currency', $currency))
            ->sortBy(fn (PlanVersion $v): int => (int) $v->prices->firstWhere('currency', $currency)?->monthly_amount)
            ->values();
    }

    public function price(string $planCode, string $currency, BillingInterval $interval): BillingPriceData
    {
        $version = $this->forCurrency($currency)->first(fn (PlanVersion $v): bool => $v->plan->code === $planCode);
        $prix = $version?->prices->firstWhere('currency', $currency);
        $montant = $prix === null ? 0 : ($interval === BillingInterval::Month ? $prix->monthly_amount : $prix->yearly_amount);

        if ($version === null || $montant <= 0) {
            throw ErrorCode::PlanNotPurchasable->problem();
        }

        return new BillingPriceData($version->id, $version->plan->code, $version->plan->name, $currency, $montant, $interval);
    }
}
