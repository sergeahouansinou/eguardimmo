<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Resources;

use App\Modules\Banking\Data\BankingCountsData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property BankingCountsData $resource
 */
final class BankingCountsResource extends JsonResource
{
    /**
     * @return array<string, int>
     */
    public function toArray(Request $request): array
    {
        return ['unmatched' => $this->resource->unmatched, 'suggested' => $this->resource->suggested];
    }
}
