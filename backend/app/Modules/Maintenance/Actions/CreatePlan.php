<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Data\NewPlanData;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Modules\Maintenance\Support\Checklists;
use App\Modules\Maintenance\Support\EquipmentReferences;
use App\Modules\Maintenance\Support\IdempotentCreation;
use App\Modules\Maintenance\Support\Operators;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use Carbon\CarbonImmutable;

final readonly class CreatePlan
{
    public function __construct(
        private MembershipDirectory $equipe,
        private EquipmentReferences $references,
        private Checklists $listes,
        private IdempotentCreation $idempotence,
        private Operators $operateurs,
    ) {}

    /**
     * Le plan naît actif. Sans première échéance, elle tombe une période de la fréquence après aujourd'hui. Rejouable par clé d'idempotence.
     *
     * @return array{plan: MaintenancePlan, replayed: bool}
     */
    public function handle(NewPlanData $donnees, string $actorKey, CarbonImmutable $today): array
    {
        $cle = $actorKey.':'.$donnees->idempotencyKey;
        $empreinte = hash('sha256', (string) json_encode([$donnees->equipmentId, $donnees->title, $donnees->description, $donnees->frequency->value, $donnees->priority->value,
            $donnees->estimatedMinutes, $donnees->assigneeUserId, $donnees->checklist, $donnees->notes, $donnees->firstDueOn], JSON_THROW_ON_ERROR));

        [$plan, $rejoue] = $this->idempotence->run(MaintenancePlan::class, $cle, $empreinte, fn (): MaintenancePlan => $this->create($donnees, $cle, $empreinte, $today));

        return ['plan' => $plan, 'replayed' => $rejoue];
    }

    private function create(NewPlanData $d, string $cle, string $empreinte, CarbonImmutable $today): MaintenancePlan
    {
        $equipement = Equipment::query()->whereKey($d->equipmentId)->first() ?? throw ErrorCode::EquipmentNotFound->problem();

        if ($d->assigneeUserId !== null && ! in_array($d->assigneeUserId, array_map(fn ($membre): string => $membre->userId, $this->equipe->activeTeam()), true)) {
            throw ErrorCode::PlanAssigneeInvalid->problem();
        }

        $plan = MaintenancePlan::query()->create([
            'reference' => $this->references->plan(),
            'equipment_id' => $equipement->id,
            'title' => $d->title,
            'description' => $d->description,
            'frequency' => $d->frequency,
            'priority' => $d->priority,
            'estimated_minutes' => $d->estimatedMinutes,
            'assignee_user_id' => $d->assigneeUserId,
            'is_active' => true,
            'next_due_on' => $d->firstDueOn ?? $d->frequency->advance($today)->toDateString(),
            'notes' => $d->notes,
            'created_by_user_id' => $this->operateurs->userId(),
            'idempotency_key' => $cle,
            'request_hash' => $empreinte,
            'lock_version' => 1,
        ]);

        $this->listes->forPlan($plan->id, $d->checklist);

        return $plan;
    }
}
