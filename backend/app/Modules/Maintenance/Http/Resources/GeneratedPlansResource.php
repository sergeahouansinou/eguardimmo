<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property list<string> $resource identifiants des interventions générées
 */
final class GeneratedPlansResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['generated' => count($this->resource), 'interventions' => $this->resource];
    }
}
