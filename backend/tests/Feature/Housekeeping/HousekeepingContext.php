<?php

declare(strict_types=1);

namespace Tests\Feature\Housekeeping;

use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Organizations\Models\Organization;
use Tests\Feature\Properties\PropertiesContext as C;

final class HousekeepingContext
{
    public static function url(Organization $organisation, string $chemin = ''): string
    {
        return C::url($organisation, "/housekeeping{$chemin}");
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function corps(string $propertyId, array $corps = []): array
    {
        return ['property_id' => $propertyId, 'cleaning_type' => 'departure', 'scheduled_on' => '2026-12-23', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creer(Organization $organisation, array $attributs = []): HousekeepingTask
    {
        return C::dans($organisation, fn (): HousekeepingTask => HousekeepingTask::factory()->create($attributs));
    }

    public static function enBase(Organization $organisation, string $id): HousekeepingTask
    {
        return C::dans($organisation, fn (): HousekeepingTask => HousekeepingTask::query()->findOrFail($id));
    }
}
