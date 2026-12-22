<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\NewApplicationData;
use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Events\OrganizationApplicationSubmitted;
use App\Modules\Organizations\Models\OrganizationApplication;
use App\Modules\Organizations\Models\OrganizationApplicationFile;
use App\Modules\Organizations\Support\ApplicationFiles;
use App\Shared\Audit\RecordAudit;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Throwable;

final readonly class ResubmitOrganizationApplication
{
    public function __construct(private ApplicationFiles $fichiers, private RecordAudit $audit) {}

    /**
     * Une demande refusée se corrige sur place : mêmes identifiants, retour à l'état « en cours », pièces remplacées une à une.
     *
     * @param  array<string, UploadedFile>  $pieces  clé = valeur de ApplicationFileRole
     */
    public function handle(OrganizationApplication $demande, NewApplicationData $donnees, array $pieces): OrganizationApplication
    {
        $ecrits = [];
        $anciens = [];

        try {
            $demande = DB::transaction(function () use ($demande, $donnees, $pieces, &$ecrits, &$anciens): OrganizationApplication {
                /** @var OrganizationApplication $verrouillee */
                $verrouillee = OrganizationApplication::query()->lockForUpdate()->findOrFail($demande->id);

                if ($verrouillee->status !== ApplicationStatus::Rejected) {
                    throw ErrorCode::ApplicationNotRejected->problem();
                }

                $maintenant = now();
                $verrouillee->forceFill([
                    ...$donnees->attributes(),
                    'status' => ApplicationStatus::Pending,
                    'issues' => null,
                    'reviewed_at' => null,
                    'accepted_terms_at' => $maintenant,
                    'submitted_at' => $maintenant,
                ])->save();

                foreach (ApplicationFileRole::cases() as $role) {
                    $piece = $pieces[$role->value] ?? null;

                    if ($piece === null) {
                        continue;
                    }

                    $ecrit = $this->fichiers->put($piece, $verrouillee->id);
                    $ecrits[] = $ecrit['path'];
                    $existant = OrganizationApplicationFile::query()->where('application_id', $verrouillee->id)->where('role', $role)->first();

                    if ($existant !== null) {
                        $anciens[] = $existant->path;
                        $existant->forceFill($ecrit)->save();
                    } else {
                        OrganizationApplicationFile::query()->create([...$ecrit, 'application_id' => $verrouillee->id, 'role' => $role]);
                    }
                }

                $manquantes = array_filter(
                    ApplicationFileRole::cases(),
                    fn (ApplicationFileRole $role): bool => $role->required() && ! OrganizationApplicationFile::query()->where('application_id', $verrouillee->id)->where('role', $role)->exists(),
                );

                if ($manquantes !== []) {
                    throw ErrorCode::ApplicationFileInvalid->problem();
                }

                $this->audit->handle('organizations.application.resubmitted', metadata: ['kind' => $donnees->kind->value, 'files' => count($ecrits)], subject: $verrouillee);

                return $verrouillee;
            });
        } catch (Throwable $erreur) {
            $this->fichiers->discard($ecrits);

            throw $erreur;
        }

        $this->fichiers->discard($anciens);
        OrganizationApplicationSubmitted::dispatch($demande->id, $demande->user_id, true);

        return $demande;
    }
}
