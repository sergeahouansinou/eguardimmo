<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Http\Resources\PublicProfileResource;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use Illuminate\Http\JsonResponse;

final class ShowPublicProfileController
{
    public function __invoke(): PublicProfileResource|JsonResponse
    {
        $profil = OrganizationPublicProfile::query()->first();

        return $profil === null
            ? response()->json(['data' => ['ref' => null, 'listed' => false, 'show_phone' => false, 'show_email' => false, 'verified' => false]])
            : new PublicProfileResource($profil);
    }
}
