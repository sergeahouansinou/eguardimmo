<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\UpdatePublicProfileData;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationLegalIdentity;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use App\Modules\Organizations\Support\AgencyRef;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class UpdatePublicProfile
{
    /**
     * Crée la fiche à la première écriture avec sa référence opaque ; la vérification (`verified_at`) n'est jamais écrite ici.
     */
    public function handle(Organization $organisation, UpdatePublicProfileData $donnees): OrganizationPublicProfile
    {
        if ($organisation->kind !== OrganizationKind::Agency) {
            throw ErrorCode::PublicProfileUnavailable->problem();
        }

        if ($donnees->listed && ! OrganizationLegalIdentity::query()->exists()) {
            throw ErrorCode::PublicProfileIncomplete->problem();
        }

        try {
            return DB::transaction(fn (): OrganizationPublicProfile => $this->write($donnees));
        } catch (UniqueConstraintViolationException) {
            return DB::transaction(fn (): OrganizationPublicProfile => $this->write($donnees));
        }
    }

    private function write(UpdatePublicProfileData $donnees): OrganizationPublicProfile
    {
        $profil = OrganizationPublicProfile::query()->lockForUpdate()->first() ?? (new OrganizationPublicProfile)->forceFill(['public_ref' => AgencyRef::generate()]);
        $profil->fill(['listed' => $donnees->listed, 'show_phone' => $donnees->showPhone, 'show_email' => $donnees->showEmail])->save();

        return $profil;
    }
}
