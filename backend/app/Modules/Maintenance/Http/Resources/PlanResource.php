<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Data\PlanLookups;
use App\Modules\Maintenance\Models\MaintenancePlan;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property MaintenancePlan $resource
 */
final class PlanResource extends JsonResource
{
    private const string RESPONSABLE_RETIRE = 'Ancien membre';

    public function __construct(MaintenancePlan $plan, private readonly PlanLookups $noms, private readonly CarbonImmutable $today)
    {
        parent::__construct($plan);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $p = $this->resource;
        $equipement = $p->equipment ?? throw new \LogicException('Plan sans équipement.');
        $etat = $this->noms->done[$p->id] ?? [];

        return [
            'id' => $p->id,
            'reference' => $p->reference,
            'title' => $p->title,
            'description' => $p->description,
            'frequency' => $p->frequency->value,
            'priority' => $p->priority->value,
            'estimated_minutes' => $p->estimated_minutes,
            'is_active' => $p->is_active,
            'is_overdue' => $p->is_active && $p->next_due_on->toDateString() < $this->today->toDateString(),
            'next_due_on' => $p->next_due_on->toDateString(),
            'last_run_on' => $p->last_run_on?->toDateString(),
            'notes' => $p->notes,
            'equipment' => [
                'id' => $equipement->id,
                'reference' => $equipement->reference,
                'name' => $equipement->name,
                'brand' => $equipement->brand,
                'category' => $equipement->category->value,
            ],
            'assignee' => $p->assignee_user_id === null ? null : ['id' => $p->assignee_user_id, 'name' => $this->noms->assignees[$p->assignee_user_id] ?? self::RESPONSABLE_RETIRE],
            'checklist' => $p->items->map(fn ($point): array => ['id' => $point->id, 'label' => $point->label, 'done' => $etat[$point->position] ?? false])->values()->all(),
            'lock_version' => $p->lock_version,
            'created_at' => $p->created_at?->toIso8601String(),
        ];
    }
}
