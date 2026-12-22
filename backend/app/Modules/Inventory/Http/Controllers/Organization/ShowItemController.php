<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Http\Resources\ItemResource;
use App\Modules\Inventory\Queries\Items;
use Illuminate\Support\Facades\Gate;

final class ShowItemController
{
    public function __invoke(string $item, Items $articles): ItemResource
    {
        $article = $articles->get($item);
        Gate::authorize('view', $article);

        return new ItemResource($articles->view($article));
    }
}
