<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Resources;

use App\Modules\Inspections\Models\Inspection;
use App\Modules\Inspections\Support\Signatories;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin Inspection
 */
final class InspectionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $client = $this->client_details;

        return [
            'id' => $this->id,
            'reference' => $this->reference,
            'lease_id' => $this->lease_id,
            'kind' => $this->kind->value,
            'status' => $this->status()->value,
            'performed_on' => $this->performed_on->toDateString(),
            'performed_by' => $this->performed_by->value,
            'notes' => $this->notes,
            'signatories' => Signatories::normalized($this->signatories),
            'exit_matches_entry' => $this->exit_matches_entry,
            'stored_file_id' => $this->stored_file_id,
            'client' => $client === null ? null : ['first_name' => $client['first_name'], 'last_name' => $client['last_name'], 'email' => $client['email']],
            'has_identity_document' => $this->identity_file_id !== null,
            'published_at' => $this->published_at?->toIso8601String(),
            'published_by_user_id' => $this->published_by_user_id,
            'created_by_user_id' => $this->created_by_user_id,
            'lock_version' => $this->lock_version,
            'created_at' => $this->created_at->toIso8601String(),
            'closed_at' => $this->closed_at?->toIso8601String(),
            'elements_count' => array_key_exists('elements_count', $this->getAttributes()) ? (int) $this->elements_count : $this->elements()->count(),
            'elements' => $this->when($this->relationLoaded('elements'), fn (): array => $this->elements->map(fn ($element): array => (new ElementResource($element))->toArray($request))->all()),
        ];
    }
}
