<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\MemberProfileData;
use App\Modules\Organizations\Models\OrganizationMember;
use Illuminate\Support\Facades\DB;

final class UpdateMemberProfile
{
    public function handle(OrganizationMember $membre, MemberProfileData $donnees): OrganizationMember
    {
        return DB::transaction(function () use ($membre, $donnees): OrganizationMember {
            $verrouille = OrganizationMember::query()->lockForUpdate()->findOrFail($membre->id);
            $verrouille->forceFill([
                'first_name' => $donnees->firstName,
                'last_name' => $donnees->lastName,
                'civility' => $donnees->civility,
                'job_title' => $donnees->jobTitle,
            ])->save();

            return $verrouille->load('user');
        });
    }
}
