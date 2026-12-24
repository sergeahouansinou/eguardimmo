<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Data\NewElementData;
use App\Modules\Inspections\Enums\ErrorCode;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Inspections\Models\InspectionElement;
use App\Modules\Inspections\Models\InspectionElementPhoto;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class AddInspectionElement
{
    public const MAX_ELEMENTS = 300;

    public function __construct(
        private DocumentStore $fichiers,
        private RecordAudit $audit,
    ) {}

    /**
     * Ajoute une ligne à un état en cours de saisie. Rejouable par `client_id`, même après la clôture : le client hors ligne
     * qui renvoie une ligne déjà reçue la retrouve au lieu d'une erreur.
     *
     * @return array{element: InspectionElement, replayed: bool}
     */
    public function handle(User $user, Inspection $etat, NewElementData $donnees): array
    {
        $existant = $this->existant($etat, $donnees->clientId);

        if ($existant !== null) {
            return $this->rejouer($existant, $donnees);
        }

        try {
            $element = DB::transaction(function () use ($user, $etat, $donnees): InspectionElement {
                $verrouille = Inspection::query()->whereKey($etat->id)->lockForUpdate()->firstOrFail();

                if ($verrouille->stored_file_id !== null) {
                    throw ErrorCode::InspectionNotInProgress->problem();
                }

                $rang = InspectionElement::query()->where('inspection_id', $etat->id)->count();

                if ($rang >= self::MAX_ELEMENTS) {
                    throw ErrorCode::InspectionElementsLimit->problem();
                }

                $element = InspectionElement::query()->create([
                    'inspection_id' => $etat->id,
                    'zone' => $donnees->zone,
                    'type' => $donnees->type,
                    'condition' => $donnees->condition,
                    'comment' => $donnees->comment,
                    'meter_reading' => $donnees->meterReading,
                    'position' => $rang + 1,
                    'client_id' => $donnees->clientId,
                ]);

                foreach ($donnees->photos as $numero => $photo) {
                    InspectionElementPhoto::query()->create([
                        'element_id' => $element->id,
                        'stored_file_id' => $this->fichiers->store($photo->source, $photo->name, FileCategory::Supporting, DocumentSubject::tenantSpace($etat->lease_id))->id,
                        'position' => $numero + 1,
                    ]);
                }

                $this->audit->handle('inspections.element.created', $user->id, ['condition' => $donnees->condition->value, 'photos' => count($donnees->photos)], $element);

                return $element;
            });
        } catch (UniqueConstraintViolationException $erreur) {
            return $this->rejouer($this->existant($etat, $donnees->clientId) ?? throw $erreur, $donnees);
        }

        return ['element' => $element->load('photos'), 'replayed' => false];
    }

    private function existant(Inspection $etat, string $clientId): ?InspectionElement
    {
        return InspectionElement::query()->with('photos')->where('inspection_id', $etat->id)->where('client_id', $clientId)->first();
    }

    /**
     * @return array{element: InspectionElement, replayed: bool}
     */
    private function rejouer(InspectionElement $existant, NewElementData $donnees): array
    {
        $memes = $existant->zone === $donnees->zone && $existant->type === $donnees->type && $existant->condition === $donnees->condition
            && $existant->comment === $donnees->comment && $existant->meter_reading === $donnees->meterReading
            && $existant->photos->count() === count($donnees->photos);

        if (! $memes) {
            throw ErrorCode::IdempotencyKeyReused->problem();
        }

        return ['element' => $existant, 'replayed' => true];
    }
}
