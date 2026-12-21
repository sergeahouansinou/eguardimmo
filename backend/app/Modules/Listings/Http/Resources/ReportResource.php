<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\ReportViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Accusé de réception : ni les détails saisis, ni le statut de modération, ni l'identifiant de l'annonce.
 *
 * @property ReportViewData $resource
 */
final class ReportResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'id' => $a->id,
            'target' => $a->target->value,
            'reason' => $a->reason->value,
            'created_at' => $a->createdAt->toIso8601String(),
        ];
    }
}
