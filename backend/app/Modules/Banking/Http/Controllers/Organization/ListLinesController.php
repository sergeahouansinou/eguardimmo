<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Controllers\Organization;

use App\Modules\Banking\Http\Requests\ListLinesRequest;
use App\Modules\Banking\Http\Resources\BankStatementLineResource;
use App\Modules\Banking\Queries\BankLines;
use App\Modules\Banking\Queries\PairedBookLines;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListLinesController
{
    public function __invoke(ListLinesRequest $request, BankLines $lignes, PairedBookLines $ecritures): AnonymousResourceCollection
    {
        $requete = $lignes->query($request->validated());
        $total = (clone $requete)->reorder()->count();
        $page = $lignes->decorate($requete->cursorPaginate($request->perPage()));

        if ($request->validated('include') === 'book') {
            $ecritures->attach($page->items());
        }

        return BankStatementLineResource::collection($page)->additional(['meta' => ['total' => $total]]);
    }
}
