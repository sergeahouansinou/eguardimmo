<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ActorKind;
use App\Modules\Maintenance\Enums\EventKind;
use App\Modules\Maintenance\Enums\InterventionOrigin;
use App\Modules\Maintenance\Enums\InterventionStatus;
use App\Modules\Maintenance\Enums\Responsibility;
use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Modules\Maintenance\Support\Checklists;
use App\Modules\Maintenance\Support\Operators;
use App\Modules\Maintenance\Support\PlanNatures;
use App\Modules\Maintenance\Support\References;
use App\Modules\Maintenance\Support\Timeline;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

final readonly class GeneratePlanInterventions
{
    private const int PLANS_PAR_APPEL = 200;

    private const int CONSERVATION_REJEU_SECONDES = 86400;

    public function __construct(
        private References $references,
        private Timeline $chronologie,
        private Checklists $listes,
        private PlanNatures $natures,
        private OrganizationDirectory $organisation,
        private Operators $operateurs,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * Une intervention par plan actif échu et sans intervention ouverte déjà générée par lui, puis avance du plan au-delà d'aujourd'hui.
     * Rejouable sans doublon : un plan dont l'intervention est ouverte est ignoré ; une clé d'idempotence rend au rejeu la même réponse.
     *
     * @return list<string> identifiants des interventions créées
     */
    public function handle(CarbonImmutable $today, ?string $idempotencyKey): array
    {
        $memo = $idempotencyKey === null ? null : sprintf('maintenance:plans:generate:%s:%s:%s', $this->contexte->id(), $this->operateurs->userId(), $idempotencyKey);

        if ($memo !== null && is_array($deja = Cache::get($memo))) {
            return array_values(array_map(strval(...), $deja));
        }

        $generees = [];
        $planIds = MaintenancePlan::query()->where('is_active', true)->where('next_due_on', '<=', $today->toDateString())
            ->orderBy('next_due_on')->orderBy('id')->limit(self::PLANS_PAR_APPEL)->pluck('id');

        foreach ($planIds as $planId) {
            $id = DB::transaction(fn (): ?string => $this->generate((string) $planId, $today));

            if ($id !== null) {
                $generees[] = $id;
            }
        }

        if ($generees !== []) {
            $this->audit->handle('maintenance.plan.generated', metadata: ['count' => count($generees)]);
        }

        if ($memo !== null) {
            Cache::put($memo, $generees, self::CONSERVATION_REJEU_SECONDES);
        }

        return $generees;
    }

    private function generate(string $planId, CarbonImmutable $today): ?string
    {
        $plan = MaintenancePlan::query()->whereKey($planId)->lockForUpdate()->first();

        if ($plan === null || ! $plan->is_active || $plan->next_due_on->toDateString() > $today->toDateString()) {
            return null;
        }

        $ouverte = Intervention::query()->where('maintenance_plan_id', $plan->id)
            ->whereIn('status', array_map(fn (InterventionStatus $s): string => $s->value, InterventionStatus::open()))->exists();

        if ($ouverte) {
            return null;
        }

        $equipement = Equipment::query()->whereKey($plan->equipment_id)->first();

        if ($equipement === null) {
            return null;
        }

        $intervention = Intervention::query()->create([
            'reference' => $this->references->next($today),
            'origin' => InterventionOrigin::Team,
            'status' => InterventionStatus::Reported,
            'priority' => $plan->priority,
            'nature_term_id' => $this->natures->termId($equipement->category),
            'title' => $plan->title,
            'description' => $plan->description ?? $plan->title,
            'property_id' => $equipement->property_id,
            'unit_id' => $equipement->unit_id,
            'equipment_id' => $equipement->id,
            'maintenance_plan_id' => $plan->id,
            'responsibility' => Responsibility::Undetermined,
            'reported_on' => $today->toDateString(),
            'due_on' => $plan->next_due_on->toDateString(),
            'currency' => $this->organisation->currency()->getCode(),
            'created_by_user_id' => $this->operateurs->userId(),
            'lock_version' => 1,
        ]);

        $this->chronologie->add($intervention, EventKind::Reported, ActorKind::Team, 'Intervention générée par le plan '.$plan->reference.'.');
        $this->listes->copyToIntervention($plan->id, $intervention->id);

        $prochaine = CarbonImmutable::parse($plan->next_due_on->toDateString());

        while ($prochaine->toDateString() <= $today->toDateString()) {
            $prochaine = $plan->frequency->advance($prochaine);
        }

        $plan->forceFill(['last_run_on' => $today->toDateString(), 'next_due_on' => $prochaine->toDateString(), 'lock_version' => $plan->lock_version + 1])->save();

        return $intervention->id;
    }
}
