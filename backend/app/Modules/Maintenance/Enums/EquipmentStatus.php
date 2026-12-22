<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

enum EquipmentStatus: string
{
    case Operational = 'operational';
    case NeedsMaintenance = 'needs_maintenance';
    case UnderRepair = 'under_repair';
    case OutOfService = 'out_of_service';

    /**
     * @return list<self>
     */
    public function next(): array
    {
        return match ($this) {
            self::Operational => [self::NeedsMaintenance],
            self::NeedsMaintenance => [self::UnderRepair, self::Operational],
            self::UnderRepair => [self::Operational, self::OutOfService],
            self::OutOfService => [self::Operational],
        };
    }

    public function canGoTo(self $cible): bool
    {
        return in_array($cible, $this->next(), true);
    }
}
