<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Actions;

use App\Modules\Incidents\Models\Incident;
use Illuminate\Support\Facades\DB;

final readonly class DeleteIncident
{
    /**
     * Suppression logique : la ligne et ses liens avec les tâches restent en base, les tâches de Planning ne sont pas touchées.
     */
    public function handle(Incident $incident): void
    {
        DB::transaction(function () use ($incident): void {
            Incident::query()->whereKey($incident->id)->lockForUpdate()->firstOrFail()->delete();
        });
    }
}
