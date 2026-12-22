<?php

declare(strict_types=1);

namespace Tests\Feature\Incidents;

use App\Modules\Incidents\Models\Incident;
use App\Modules\Organizations\Models\Organization;
use Tests\Feature\Properties\PropertiesContext as C;

final class IncidentsContext
{
    public static function url(Organization $organisation, string $chemin = ''): string
    {
        return C::url($organisation, "/incidents{$chemin}");
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function incident(string $unitId, array $corps = []): array
    {
        return ['unit_id' => $unitId, 'zone' => 'Cuisine', 'element' => 'Plomberie', 'priority' => 'medium', 'description' => 'Fuite sous l\'évier', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creer(Organization $organisation, array $attributs = []): Incident
    {
        return C::dans($organisation, fn (): Incident => Incident::factory()->create($attributs));
    }

    public static function enBase(Organization $organisation, string $id): Incident
    {
        return C::dans($organisation, fn (): Incident => Incident::withTrashed()->findOrFail($id));
    }
}
