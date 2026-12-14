<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Queries;

use App\Modules\OwnerFunds\Data\PayoutBatchViewData;
use App\Modules\OwnerFunds\Data\PayoutLineData;
use App\Modules\OwnerFunds\Data\PayoutRunData;
use App\Modules\OwnerFunds\Enums\HoldKind;
use App\Modules\OwnerFunds\Enums\PayoutItemStatus;
use App\Modules\OwnerFunds\Models\PayoutBatch;
use App\Modules\OwnerFunds\Models\PayoutHold;
use App\Modules\OwnerFunds\Models\PayoutItem;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

final class PayoutBoard
{
    public function batch(string $id): ?PayoutBatchViewData
    {
        $lot = Str::isUuid($id) ? PayoutBatch::query()->whereKey($id)->first() : null;

        if ($lot === null) {
            return null;
        }

        return new PayoutBatchViewData(
            $lot->id,
            $lot->number,
            $lot->status->value,
            $lot->lock_version,
            $lot->second_approver_required,
            CarbonImmutable::instance($lot->created_at ?? now()),
            $lot->validated_at === null ? null : CarbonImmutable::instance($lot->validated_at),
            array_values($lot->items()->get()->map(fn (PayoutItem $e): PayoutLineData => $this->line($e, $lot->number))->all()),
        );
    }

    /**
     * Virements exécutés ou retournés, du plus récent au plus ancien.
     *
     * @return array{items: list<PayoutLineData>, next: string|null}
     */
    public function paid(?string $mandantPartyId, int $perPage, ?string $cursor): array
    {
        $requete = PayoutItem::query()->whereIn('status', [PayoutItemStatus::Paid->value, PayoutItemStatus::Returned->value])->orderByDesc('id');

        if ($mandantPartyId !== null) {
            $requete->where('mandant_party_id', $mandantPartyId);
        }

        $page = $requete->cursorPaginate($perPage, ['*'], 'cursor', $cursor);
        $elements = collect($page->items());
        $numeros = PayoutBatch::query()->whereIn('id', $elements->pluck('batch_id')->unique()->all())->pluck('number', 'id');

        return [
            'items' => array_values($elements->map(fn (PayoutItem $e): PayoutLineData => $this->line($e, $numeros[$e->batch_id] ?? null))->all()),
            'next' => $page->nextCursor()?->encode(),
        ];
    }

    public function paidCount(): int
    {
        return PayoutItem::query()->where('status', PayoutItemStatus::Paid->value)->count();
    }

    /**
     * @return array<string, PayoutLineData> par mandant : le reversement vivant (inclus ou en attente)
     */
    public function live(): array
    {
        $vivants = [];

        foreach (PayoutItem::query()->whereIn('status', [PayoutItemStatus::Included->value, PayoutItemStatus::Pending->value])->get() as $e) {
            $vivants[$e->mandant_party_id] = $this->line($e, null);
        }

        return $vivants;
    }

    /**
     * @return array<string, array{full: bool, reserve: int}> par mandant, retenues actives
     */
    public function holds(): array
    {
        $retenues = [];

        foreach (PayoutHold::query()->whereNull('released_at')->get() as $r) {
            $courant = $retenues[$r->mandant_party_id] ?? ['full' => false, 'reserve' => 0];
            $retenues[$r->mandant_party_id] = [
                'full' => $courant['full'] || $r->kind === HoldKind::Full,
                'reserve' => $courant['reserve'] + (int) $r->amount?->getAmount(),
            ];
        }

        return $retenues;
    }

    public function lastRun(): ?PayoutRunData
    {
        $dernier = PayoutItem::query()->where('status', PayoutItemStatus::Paid->value)->orderByDesc('executed_on')->orderByDesc('id')->first();

        if ($dernier === null || $dernier->executed_on === null) {
            return null;
        }

        $payes = PayoutItem::query()->where('batch_id', $dernier->batch_id)->where('status', PayoutItemStatus::Paid->value)->get();

        return new PayoutRunData(
            $dernier->batch_id,
            PayoutBatch::query()->whereKey($dernier->batch_id)->first()?->number,
            $dernier->executed_on->toDateString(),
            $payes->count(),
            (int) $payes->sum(fn (PayoutItem $e): int => (int) $e->net_amount->getAmount()),
        );
    }

    private function line(PayoutItem $e, ?string $numero): PayoutLineData
    {
        return new PayoutLineData(
            $e->id,
            $e->batch_id,
            $numero,
            $e->mandant_party_id,
            $e->status->value,
            $e->exclusion_reason?->value,
            (int) $e->net_amount->getAmount(),
            (int) $e->fees_settled_amount->getAmount(),
            $e->bank_account_id,
            $e->bank_last4,
            $e->executed_on?->toDateString(),
            $e->bank_reference,
        );
    }
}
