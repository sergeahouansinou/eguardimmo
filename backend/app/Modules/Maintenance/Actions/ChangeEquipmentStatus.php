<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\Equipment;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class ChangeEquipmentStatus
{
    public function __construct(private RecordAudit $audit) {}

    public function handle(string $equipmentId, EquipmentStatus $vers, ?int $lockVersion): Equipment
    {
        return DB::transaction(function () use ($equipmentId, $vers, $lockVersion): Equipment {
            $equipement = Equipment::query()->whereKey($equipmentId)->lockForUpdate()->first() ?? throw ErrorCode::EquipmentNotFound->problem();

            if ($lockVersion !== null && $equipement->lock_version !== $lockVersion) {
                throw ErrorCode::EquipmentStaleVersion->problem();
            }

            $depart = $equipement->status;

            if (! $depart->canGoTo($vers)) {
                throw ErrorCode::EquipmentTransitionInvalid->problem();
            }

            $equipement->forceFill(['status' => $vers, 'lock_version' => $equipement->lock_version + 1])->save();
            $this->audit->handle('maintenance.equipment.status_changed', subject: $equipement, metadata: ['reference' => $equipement->reference, 'from' => $depart->value, 'to' => $vers->value]);

            return $equipement;
        });
    }
}
