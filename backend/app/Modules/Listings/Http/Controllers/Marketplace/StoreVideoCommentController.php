<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\AddVideoComment;
use App\Modules\Listings\Http\Requests\StoreVideoCommentRequest;
use App\Modules\Listings\Http\Resources\VideoCommentResource;
use Illuminate\Http\JsonResponse;

final class StoreVideoCommentController
{
    public function __invoke(string $ref, StoreVideoCommentRequest $request, AddVideoComment $commenter): JsonResponse
    {
        $commentaire = $commenter->handle((string) $request->user()?->getAuthIdentifier(), $ref, $request->text(), $request->parentId());

        return (new VideoCommentResource($commentaire))->response()->setStatusCode(201);
    }
}
