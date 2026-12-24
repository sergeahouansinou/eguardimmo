<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\VideoReportViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Accusé de réception : ni les détails saisis, ni le statut de modération, ni l'identifiant de la vidéo.
 *
 * @property VideoReportViewData $resource
 */
final class VideoReportResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $r = $this->resource;

        return ['id' => $r->id, 'reason' => $r->reason->value, 'created_at' => $r->createdAt->toIso8601String()];
    }
}
