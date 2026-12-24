<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Data\NewApplicationData;
use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Events\OrganizationApplicationSubmitted;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationApplication;
use App\Modules\Organizations\Models\OrganizationApplicationFile;
use App\Modules\Organizations\Support\ApplicationFiles;
use App\Shared\Audit\RecordAudit;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Throwable;

final readonly class SubmitOrganizationApplication
{
    public function __construct(private ApplicationFiles $fichiers, private RecordAudit $audit) {}

    /**
     * @param  array<string, UploadedFile>  $pieces  clé = valeur de ApplicationFileRole
     */
    public function handle(User $demandeur, NewApplicationData $donnees, array $pieces): OrganizationApplication
    {
        $ecrits = [];

        try {
            $demande = DB::transaction(function () use ($demandeur, $donnees, $pieces, &$ecrits): OrganizationApplication {
                // Le verrou de la ligne users sérialise deux dépôts concurrents du même compte.
                User::query()->whereKey($demandeur->id)->lockForUpdate()->firstOrFail();

                $ouverte = OrganizationApplication::query()
                    ->where('user_id', $demandeur->id)
                    ->whereIn('status', [ApplicationStatus::Pending, ApplicationStatus::Rejected])
                    ->exists();

                if ($ouverte) {
                    throw ErrorCode::ApplicationAlreadyOpen->problem();
                }

                if (Organization::query()->where('created_by_user_id', $demandeur->id)->count() >= (int) config('organizations.creation.max_owned_per_user')) {
                    throw ErrorCode::OrganizationLimitReached->problem();
                }

                $maintenant = now();
                $demande = OrganizationApplication::query()->create([
                    ...$donnees->attributes(),
                    'user_id' => $demandeur->id,
                    'status' => ApplicationStatus::Pending,
                    'accepted_terms_at' => $maintenant,
                    'submitted_at' => $maintenant,
                ]);

                foreach (ApplicationFileRole::cases() as $role) {
                    $piece = $pieces[$role->value] ?? null;

                    if ($piece === null) {
                        continue;
                    }

                    $ecrit = $this->fichiers->put($piece, $demande->id);
                    $ecrits[] = $ecrit['path'];
                    OrganizationApplicationFile::query()->create([...$ecrit, 'application_id' => $demande->id, 'role' => $role]);
                }

                $this->audit->handle('organizations.application.submitted', actorId: $demandeur->id, metadata: ['kind' => $donnees->kind->value, 'files' => count($ecrits)], subject: $demande);

                return $demande;
            });
        } catch (Throwable $erreur) {
            $this->fichiers->discard($ecrits);

            throw $erreur;
        }

        OrganizationApplicationSubmitted::dispatch($demande->id, $demandeur->id, false);

        return $demande;
    }
}
