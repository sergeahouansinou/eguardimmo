<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inventory\Actions\CreateItem;
use App\Modules\Inventory\Http\Requests\CreateItemRequest;
use App\Modules\Inventory\Http\Resources\ItemResource;
use App\Modules\Inventory\Queries\Items;
use Illuminate\Http\JsonResponse;

final class CreateItemController
{
    public function __invoke(CreateItemRequest $request, CreateItem $creer, Items $articles): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new ItemResource($articles->view($creer->handle($user->id, $request->toData()))))->response()->setStatusCode(201);
    }
}
