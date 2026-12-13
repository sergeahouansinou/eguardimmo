<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Support\OrganizationLogoFiles;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Throwable;

final readonly class ReplaceOrganizationLogo
{
    public function __construct(
        private DocumentStore $documents,
        private RecordAudit $audit,
        private OrganizationLogoFiles $fichiers,
    ) {}

    public function handle(Organization $organisation, string $chemin): Organization
    {
        $nouveau = $this->documents->store(FileSource::path($chemin), 'Logo de l\'organisation', FileCategory::Supporting);

        try {
            $ancien = DB::transaction(function () use ($organisation, $nouveau): ?string {
                /** @var Organization $verrouillee */
                $verrouillee = Organization::query()->lockForUpdate()->findOrFail($organisation->id);
                $ancien = $verrouillee->logo_file_id;
                $verrouillee->forceFill(['logo_file_id' => $nouveau->id])->save();
                $this->audit->handle('organizations.logo.updated', subject: $verrouillee, metadata: ['replaced' => $ancien !== null]);

                return $ancien;
            });
        } catch (Throwable $erreur) {
            $this->fichiers->discard($nouveau->id);

            throw $erreur;
        }

        $this->fichiers->discard($ancien);

        return $organisation->refresh();
    }
}
