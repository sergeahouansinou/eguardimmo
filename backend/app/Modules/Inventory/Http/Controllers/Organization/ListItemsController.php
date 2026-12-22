<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Http\Requests\ListItemsRequest;
use App\Modules\Inventory\Http\Resources\ItemResource;
use App\Modules\Inventory\Queries\Items;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListItemsController
{
    public function __invoke(ListItemsRequest $request, Items $articles): AnonymousResourceCollection
    {
        $page = $articles->page($request->filters());

        return ItemResource::collection($page->rows)->additional(['meta' => $page->meta]);
    }
}
