<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\InterventionChecklistItem;
use App\Modules\Maintenance\Support\Locks;
use App\Modules\Maintenance\Support\Operators;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class ToggleChecklistItem
{
    public function __construct(
        private Locks $verrous,
        private Operators $operateurs,
        private RecordAudit $audit,
    ) {}

    /**
     * Ne touche pas à `lock_version` : cocher un point n'est pas une transition de l'intervention, mais elle se fige avec son état terminal.
     */
    public function handle(string $interventionId, string $itemId, bool $done): InterventionChecklistItem
    {
        return DB::transaction(function () use ($interventionId, $itemId, $done): InterventionChecklistItem {
            $intervention = $this->verrous->intervention($interventionId);

            if ($intervention->status->isTerminal()) {
                throw ErrorCode::TransitionInvalid->problem();
            }

            $item = InterventionChecklistItem::query()->whereKey($itemId)->where('intervention_id', $intervention->id)->lockForUpdate()->first()
                ?? throw ErrorCode::ChecklistItemNotFound->problem();

            $item->forceFill([
                'done' => $done,
                'done_at' => $done ? now() : null,
                'done_by_user_id' => $done ? $this->operateurs->userId() : null,
            ])->save();

            $this->audit->handle('maintenance.checklist.toggled', subject: $item, metadata: ['intervention_id' => $intervention->id, 'done' => $done]);

            return $item;
        });
    }
}
