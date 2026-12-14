<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Http\Requests\ListJournalLinesRequest;
use App\Modules\Accounting\Http\Resources\JournalLinePageResource;
use App\Modules\Accounting\Queries\JournalLines;
use Illuminate\Http\JsonResponse;

final class ListJournalLinesController
{
    public function __invoke(ListJournalLinesRequest $request, JournalLines $lignes): JsonResponse
    {
        return (new JournalLinePageResource($lignes->page($request->toData())))->response()->header('Cache-Control', 'no-store, private');
    }
}
