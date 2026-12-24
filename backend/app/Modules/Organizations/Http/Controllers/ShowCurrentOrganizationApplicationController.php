<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Http\Resources\OrganizationApplicationResource;
use App\Modules\Organizations\Models\OrganizationApplication;
use Illuminate\Http\Request;

final class ShowCurrentOrganizationApplicationController
{
    public function __invoke(Request $request): OrganizationApplicationResource
    {
        /** @var User $user */
        $user = $request->user();

        $demande = OrganizationApplication::query()
            ->where('user_id', $user->id)
            ->orderByDesc('submitted_at')
            ->orderByDesc('id')
            ->first() ?? throw ErrorCode::ApplicationNotFound->problem();

        return new OrganizationApplicationResource($demande);
    }
}
