<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\DeleteVideoComment;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DeleteVideoCommentController
{
    public function __invoke(string $ref, string $comment, Request $request, DeleteVideoComment $supprimer): Response
    {
        $supprimer->handle((string) $request->user()?->getAuthIdentifier(), $ref, $comment);

        return response()->noContent();
    }
}
