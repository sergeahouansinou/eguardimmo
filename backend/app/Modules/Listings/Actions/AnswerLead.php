<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Models\ListingLead;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class AnswerLead
{
    /**
     * Rejouable : une demande déjà traitée reste telle quelle ; seule la visite planifiée peut encore s'y rattacher, une fois.
     * L'événement de l'agenda est un identifiant opaque (Planning n'est pas un module de Listings).
     */
    public function handle(ListingLead $demande, ?string $eventId): ListingLead
    {
        return DB::transaction(function () use ($demande, $eventId): ListingLead {
            $courante = ListingLead::query()->whereKey($demande->id)->lockForUpdate()->first() ?? throw ErrorCode::LeadNotFound->problem();

            if ($courante->status === LeadStatus::Answered) {
                if ($eventId !== null && $courante->event_id === null) {
                    $courante->forceFill(['event_id' => $eventId])->save();
                }

                return $courante;
            }

            $courante->forceFill(['status' => LeadStatus::Answered, 'answered_at' => CarbonImmutable::now(), 'event_id' => $eventId])->save();

            return $courante;
        });
    }
}
