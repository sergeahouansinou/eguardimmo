<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Data\ClosingData;
use App\Modules\Inspections\Enums\ErrorCode;
use App\Modules\Inspections\Enums\SignatoryOutcome;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Inspections\Models\InspectionElement;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class CloseInspection
{
    public function __construct(
        private DocumentStore $fichiers,
        private RecordAudit $audit,
    ) {}

    /**
     * Fige la saisie : le PDF signé, les signataires (refus compris, avec leur motif), le client présent et sa pièce d'identité éventuelle.
     * L'état reste invisible du locataire jusqu'à sa publication.
     */
    public function handle(Inspection $etat, User $user, ClosingData $donnees): Inspection
    {
        return DB::transaction(function () use ($etat, $user, $donnees): Inspection {
            $verrouille = Inspection::query()->whereKey($etat->id)->lockForUpdate()->firstOrFail();

            if ($verrouille->stored_file_id !== null) {
                throw ErrorCode::InspectionNotInProgress->problem();
            }

            if ($verrouille->lock_version !== $donnees->lockVersion) {
                throw ErrorCode::InspectionStaleVersion->problem();
            }

            $elements = InspectionElement::query()->where('inspection_id', $verrouille->id)->count();

            if ($elements === 0) {
                throw ErrorCode::InspectionNotClosable->problem();
            }

            $sujet = DocumentSubject::tenantSpace($verrouille->lease_id);
            $rapport = $this->fichiers->store($donnees->report, $donnees->reportName, FileCategory::Supporting, $sujet);
            $identite = $donnees->identityPhoto === null ? null : $this->fichiers->store($donnees->identityPhoto->source, $donnees->identityPhoto->name, FileCategory::Supporting, $sujet);

            $verrouille->forceFill([
                'stored_file_id' => $rapport->id,
                'signatories' => $donnees->signatories,
                'client_details' => $donnees->client,
                'identity_file_id' => $identite?->id,
                'closed_at' => now(),
                'lock_version' => $verrouille->lock_version + 1,
            ])->save();

            $refus = count(array_filter($donnees->signatories, fn (array $s): bool => $s['outcome'] === SignatoryOutcome::Refused->value));
            $this->audit->handle('inspections.inspection.closed', $user->id, [
                'elements' => $elements,
                'signed' => count($donnees->signatories) - $refus,
                'refused' => $refus,
                'identity_document' => $identite !== null,
            ], $verrouille);

            return $verrouille;
        });
    }
}
