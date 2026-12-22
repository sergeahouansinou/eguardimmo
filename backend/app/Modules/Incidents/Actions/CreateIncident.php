<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Actions;

use App\Modules\Incidents\Data\NewIncidentData;
use App\Modules\Incidents\Enums\ErrorCode;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ApiProblem;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class CreateIncident
{
    public function __construct(
        private UnitDirectory $lots,
        private LeaseDirectory $baux,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * Rejouable par `client_id` : le même identifiant avec le même contenu rend l'incident déjà créé, avec un autre contenu il est refusé.
     *
     * @return array{incident: Incident, replayed: bool}
     */
    public function handle(string $userId, NewIncidentData $donnees): array
    {
        if ($donnees->clientId !== null && ($existant = Incident::query()->where('client_id', $donnees->clientId)->first()) !== null) {
            return $this->rejouer($existant, $donnees);
        }

        try {
            $lot = $this->lots->find($donnees->unitId);
        } catch (ApiProblem) {
            throw ErrorCode::UnitInvalid->problem();
        }

        $aujourdhui = CarbonImmutable::now($this->organisation->timezone());
        $bail = $this->bailEnCours($lot->id, $aujourdhui);

        try {
            $incident = DB::transaction(fn (): Incident => Incident::query()->create([
                'unit_id' => $lot->id,
                'property_id' => $lot->propertyId,
                'lease_id' => $bail,
                'zone' => $donnees->zone,
                'element' => $donnees->element,
                'condition' => $donnees->condition,
                'condition_note' => $donnees->conditionNote,
                'inspection_id' => $donnees->inspectionId,
                'inspection_element_id' => $donnees->inspectionElementId,
                'priority' => $donnees->priority,
                'status' => IncidentStatus::Pending,
                'description' => $donnees->description,
                'reported_by_user_id' => $userId,
                'reported_on' => $aujourdhui->toDateString(),
                'client_id' => $donnees->clientId,
                'lock_version' => 1,
            ]));
        } catch (UniqueConstraintViolationException $erreur) {
            return $this->rejouer(Incident::query()->where('client_id', $donnees->clientId)->firstOr(fn () => throw $erreur), $donnees);
        }

        return ['incident' => $incident, 'replayed' => false];
    }

    private function bailEnCours(string $unitId, CarbonImmutable $jour): ?string
    {
        $occupations = $this->baux->occupancyAt([$unitId], $jour);

        foreach ($occupations as $occupation) {
            if ($occupation->isMain) {
                return $occupation->leaseId;
            }
        }

        return $occupations[0]->leaseId ?? null;
    }

    /**
     * @return array{incident: Incident, replayed: bool}
     */
    private function rejouer(Incident $existant, NewIncidentData $donnees): array
    {
        $memes = $existant->unit_id === $donnees->unitId
            && $existant->zone === $donnees->zone
            && $existant->element === $donnees->element
            && $existant->condition === $donnees->condition
            && $existant->condition_note === $donnees->conditionNote
            && $existant->inspection_id === $donnees->inspectionId
            && $existant->inspection_element_id === $donnees->inspectionElementId
            && $existant->priority === $donnees->priority
            && $existant->description === $donnees->description;

        if (! $memes) {
            throw ErrorCode::IdempotencyKeyReused->problem();
        }

        return ['incident' => $existant, 'replayed' => true];
    }
}
