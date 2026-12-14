<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Queries;

use App\Modules\OwnerFunds\Data\MandantPayoutData;
use App\Modules\OwnerFunds\Data\MandantPayoutHistoryData;
use App\Modules\OwnerFunds\Enums\PayoutItemStatus;
use App\Modules\OwnerFunds\Models\PayoutBatch;
use App\Modules\OwnerFunds\Models\PayoutItem;
use Illuminate\Support\Str;

final readonly class MandantPayouts
{
    public function of(string $mandantPartyId, int $limit): MandantPayoutHistoryData
    {
        if (! Str::isUuid($mandantPartyId)) {
            return new MandantPayoutHistoryData(0, []);
        }

        $requete = PayoutItem::query()
            ->where('mandant_party_id', $mandantPartyId)
            ->whereIn('status', [PayoutItemStatus::Pending->value, PayoutItemStatus::Paid->value, PayoutItemStatus::Returned->value]);
        $total = (clone $requete)->count();
        $elements = $requete->orderByDesc('id')->limit($limit)->get();
        $lots = PayoutBatch::query()->whereIn('id', $elements->pluck('batch_id')->unique()->all())->get()->keyBy('id');

        return new MandantPayoutHistoryData($total, array_values($elements->map(function (PayoutItem $e) use ($lots): MandantPayoutData {
            $lot = $lots->get($e->batch_id);

            return new MandantPayoutData(
                $e->id,
                $e->batch_id,
                $lot?->number,
                $e->status->value,
                $lot?->execution_on?->toDateString(),
                $e->executed_on?->toDateString(),
                $e->net_amount,
                $e->fees_settled_amount,
                $e->bank_last4,
            );
        })->all()));
    }
}
