<?php

declare(strict_types=1);

namespace App\Modules\Documents\Http\Resources;

use App\Modules\Documents\Models\Certificate;
use App\Modules\Documents\Support\IssuerNames;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property array{total: int, with_file: int, valid: int, to_renew: int, expired: int, professional_card_valid: bool, next_expiry: Certificate|null, alerts: list<Certificate>} $resource
 */
final class CertificateSummaryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $resume = $this->resource;
        $prochaine = $resume['next_expiry'];
        $pieces = [...$resume['alerts'], ...($prochaine === null ? [] : [$prochaine])];
        app(IssuerNames::class)->prime(array_values(array_filter(array_map(fn (Certificate $p): ?string => $p->issuer_party_id, $pieces))));
        $forme = fn (Certificate $piece): array => (new CertificateResource($piece))->toArray($request);

        return [
            ...$resume,
            'next_expiry' => $prochaine === null ? null : [
                'days' => (int) CarbonImmutable::today()->diffInDays($prochaine->expires_on),
                'certificate' => $forme($prochaine),
            ],
            'alerts' => array_map($forme, $resume['alerts']),
        ];
    }
}
