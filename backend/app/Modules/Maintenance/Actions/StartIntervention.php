<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ActorKind;
use App\Modules\Maintenance\Enums\EventKind;
use App\Modules\Maintenance\Enums\InterventionStatus;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Support\Locks;
use App\Modules\Maintenance\Support\Timeline;
use App\Modules\Maintenance\Support\Transitions;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class StartIntervention
{
    public function __construct(
        private Locks $verrous,
        private Transitions $transitions,
        private Timeline $chronologie,
        private RecordAudit $audit,
    ) {}

    public function handle(string $interventionId, int $lockVersion, CarbonImmutable $today): Intervention
    {
        return DB::transaction(function () use ($interventionId, $lockVersion, $today): Intervention {
            $intervention = $this->verrous->intervention($interventionId);
            $this->verrous->expectVersion($intervention, $lockVersion);
            $this->transitions->assertIn($intervention, InterventionStatus::Scheduled);

            $this->transitions->apply($intervention, InterventionStatus::InProgress, ['started_on' => $today->toDateString()]);
            $this->chronologie->add($intervention, EventKind::Started, ActorKind::Team, 'Travaux démarrés.', locataire: true);
            $this->audit->handle('maintenance.intervention.started', subject: $intervention, metadata: ['reference' => $intervention->reference]);

            return $intervention;
        });
    }
}
