<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Enums\ErrorCode;
use App\Modules\Inspections\Enums\InspectionKind;
use App\Modules\Inspections\Mail\InspectionReportMail;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;

final readonly class SendInspectionReport
{
    public function __construct(
        private OrganizationDirectory $organisations,
        private RecordAudit $audit,
    ) {}

    /**
     * Met en file le PDF de l'état à l'adresse saisie, après le commit. Le renvoi est permis ; l'adresse n'est ni journalisée ni écrite
     * en base : l'audit n'en garde que l'empreinte HMAC.
     */
    public function handle(Inspection $etat, User $user, string $adresse): void
    {
        $fichier = $etat->stored_file_id ?? throw ErrorCode::InspectionReportUnavailable->problem();
        $nom = $this->organisations->names([$etat->organization_id])[$etat->organization_id] ?? '';
        $courriel = new InspectionReportMail($nom, $etat->reference, $etat->kind === InspectionKind::Exit, $etat->organization_id, $fichier);

        DB::transaction(function () use ($etat, $user, $adresse, $courriel): void {
            $this->audit->handle('inspections.inspection.sent', $user->id, ['recipient_hmac' => $this->audit->fingerprint($adresse)], $etat);
            DB::afterCommit(fn () => Mail::to($adresse)->queue($courriel));
        });
    }
}
