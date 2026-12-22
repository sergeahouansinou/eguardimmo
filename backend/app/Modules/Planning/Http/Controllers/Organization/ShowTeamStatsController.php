<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Requests\TeamStatsRequest;
use App\Modules\Planning\Http\Resources\TeamStatsResource;
use App\Modules\Planning\Queries\TeamStats;

final class ShowTeamStatsController
{
    public function __invoke(TeamStatsRequest $request, TeamStats $stats): TeamStatsResource
    {
        return new TeamStatsResource($stats->get($request->from(), $request->to()));
    }
}
