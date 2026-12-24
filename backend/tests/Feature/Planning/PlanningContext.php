<?php

declare(strict_types=1);

namespace Tests\Feature\Planning;

use App\Modules\Organizations\Models\Organization;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningEvent;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Models\PlanningTask;
use App\Modules\Planning\Models\PlanningUnavailability;
use Tests\Feature\Properties\PropertiesContext as C;

final class PlanningContext
{
    public static function url(Organization $organisation, string $chemin = ''): string
    {
        return C::url($organisation, "/planning{$chemin}");
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function evenement(array $corps = []): array
    {
        return ['kind' => 'appointment', 'title' => 'Rendez-vous syndic', 'starts_on' => '2026-12-01', 'start_time' => '10:00', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function tache(array $corps = []): array
    {
        return ['title' => 'Relancer le syndic', 'due_on' => '2026-12-01', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerEvenement(Organization $organisation, array $attributs = []): PlanningEvent
    {
        return C::dans($organisation, fn (): PlanningEvent => PlanningEvent::factory()->create($attributs));
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerTache(Organization $organisation, array $attributs = []): PlanningTask
    {
        return C::dans($organisation, fn (): PlanningTask => PlanningTask::factory()->create($attributs));
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function service(array $corps = []): array
    {
        return ['name' => 'Service du matin', 'type' => 'morning', 'start_time' => '07:00', 'end_time' => '15:00', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerService(Organization $organisation, array $attributs = []): PlanningService
    {
        return C::dans($organisation, fn (): PlanningService => PlanningService::factory()->create($attributs));
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerAffectation(Organization $organisation, PlanningService $service, array $attributs = []): PlanningAssignment
    {
        return C::dans($organisation, fn (): PlanningAssignment => PlanningAssignment::factory()->create(['service_id' => $service->id, ...$attributs]));
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerIndisponibilite(Organization $organisation, array $attributs = []): PlanningUnavailability
    {
        return C::dans($organisation, fn (): PlanningUnavailability => PlanningUnavailability::factory()->create($attributs));
    }
}
