<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Actions;

use App\Modules\Incidents\Enums\ErrorCode;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class ChangeIncidentStatus
{
    public function __construct(private OrganizationDirectory $organisation) {}

    /**
     * Toute transition entre les cinq statuts est permise ; seul un statut identique est refusé. La date de résolution
     * n'existe que pour `resolved` et se pose le jour du changement, dans le fuseau de l'organisation.
     */
    public function handle(Incident $incident, IncidentStatus $cible, int $lockVersion): Incident
    {
        $aujourdhui = CarbonImmutable::now($this->organisation->timezone())->toDateString();

        return DB::transaction(function () use ($incident, $cible, $lockVersion, $aujourdhui): Incident {
            $verrouille = Incident::query()->whereKey($incident->id)->lockForUpdate()->firstOrFail();

            if ($verrouille->lock_version !== $lockVersion) {
                throw ErrorCode::VersionConflict->problem();
            }

            if ($verrouille->status === $cible) {
                throw ErrorCode::StatusUnchanged->problem();
            }

            $verrouille->forceFill([
                'status' => $cible,
                'resolved_on' => $cible === IncidentStatus::Resolved ? $aujourdhui : null,
                'lock_version' => $lockVersion + 1,
            ])->save();

            return $verrouille;
        });
    }
}
