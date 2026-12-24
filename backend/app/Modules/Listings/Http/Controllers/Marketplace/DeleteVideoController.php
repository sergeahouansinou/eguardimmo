<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Actions\RemoveOwnVideo;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DeleteVideoController
{
    public function __invoke(string $ref, Request $request, RemoveOwnVideo $retirer): Response
    {
        $utilisateur = $request->user();

        $retirer->handle((string) $utilisateur?->getAuthIdentifier(), $utilisateur instanceof User && $utilisateur->hasConfirmedTwoFactor(), $ref);

        return response()->noContent();
    }
}
