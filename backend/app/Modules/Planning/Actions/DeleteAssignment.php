<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Models\PlanningAssignment;

final readonly class DeleteAssignment
{
    public function handle(PlanningAssignment $affectation): void
    {
        $affectation->delete();
    }
}
