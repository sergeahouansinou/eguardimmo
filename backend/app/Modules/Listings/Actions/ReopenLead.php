<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Models\ListingLead;
use Illuminate\Support\Facades\DB;

final readonly class ReopenLead
{
    /**
     * Rejouable : une demande déjà « nouvelle » reste telle quelle. La visite planifiée (event_id) est conservée.
     */
    public function handle(ListingLead $demande): ListingLead
    {
        return DB::transaction(function () use ($demande): ListingLead {
            $courante = ListingLead::query()->whereKey($demande->id)->lockForUpdate()->first() ?? throw ErrorCode::LeadNotFound->problem();

            if ($courante->status === LeadStatus::New) {
                return $courante;
            }

            $courante->forceFill(['status' => LeadStatus::New, 'answered_at' => null])->save();

            return $courante;
        });
    }
}
