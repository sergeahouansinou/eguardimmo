<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Requests\ListInterventionsRequest;
use App\Modules\Maintenance\Http\Resources\InterventionPageResource;
use App\Modules\Maintenance\Queries\InterventionFigures;
use App\Modules\Maintenance\Queries\Interventions;
use Carbon\CarbonImmutable;
use Illuminate\Pagination\LengthAwarePaginator;

final class ListInterventionsController
{
    public function __invoke(ListInterventionsRequest $request, Interventions $interventions, InterventionFigures $indicateurs): InterventionPageResource
    {
        $filtres = $request->filters();
        $today = CarbonImmutable::today();
        $page = $interventions->page($filtres, $today);
        $meta = ['tabs' => $interventions->tabs($filtres), 'kpis' => $indicateurs->of($today)];

        if ($page instanceof LengthAwarePaginator) {
            $meta['page'] = $page->currentPage();
        }

        return (new InterventionPageResource($page, $interventions->lookups($page->getCollection())))->additional(['meta' => $meta]);
    }
}
