<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Actions\UpdateItem;
use App\Modules\Inventory\Http\Requests\UpdateItemRequest;
use App\Modules\Inventory\Http\Resources\ItemResource;
use App\Modules\Inventory\Queries\Items;
use Illuminate\Support\Facades\Gate;

final class UpdateItemController
{
    public function __invoke(string $item, UpdateItemRequest $request, Items $articles, UpdateItem $modifier): ItemResource
    {
        $article = $articles->get($item);
        Gate::authorize('update', $article);

        return new ItemResource($articles->view($modifier->handle($article->id, $request->toData())));
    }
}
