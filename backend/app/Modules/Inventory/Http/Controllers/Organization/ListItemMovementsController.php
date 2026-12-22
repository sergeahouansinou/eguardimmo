<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Http\Requests\ListMovementsRequest;
use App\Modules\Inventory\Http\Resources\MovementResource;
use App\Modules\Inventory\Queries\Items;
use App\Modules\Inventory\Queries\Movements;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Gate;

final class ListItemMovementsController
{
    public function __invoke(string $item, ListMovementsRequest $request, Items $articles, Movements $mouvements): AnonymousResourceCollection
    {
        $article = $articles->get($item);
        Gate::authorize('view', $article);
        $page = $mouvements->page($request->filters($article->id));

        return MovementResource::collection($page->rows)->additional(['meta' => $page->meta]);
    }
}
