<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Support\OrganizationLogoFiles;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class RemoveOrganizationLogo
{
    public function __construct(
        private RecordAudit $audit,
        private OrganizationLogoFiles $fichiers,
    ) {}

    public function handle(Organization $organisation): Organization
    {
        $ancien = DB::transaction(function () use ($organisation): ?string {
            /** @var Organization $verrouillee */
            $verrouillee = Organization::query()->lockForUpdate()->findOrFail($organisation->id);
            $ancien = $verrouillee->logo_file_id;

            if ($ancien !== null) {
                $verrouillee->forceFill(['logo_file_id' => null])->save();
                $this->audit->handle('organizations.logo.removed', subject: $verrouillee);
            }

            return $ancien;
        });

        $this->fichiers->discard($ancien);

        return $organisation->refresh();
    }
}
