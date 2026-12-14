<?php

declare(strict_types=1);

namespace App\Modules\Parties\Queries;

use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Parties\Models\ContactPoint;
use App\Modules\Parties\Models\Party;

/**
 * Identité et coordonnées principales de plusieurs parties, en un nombre de requêtes fixe.
 */
final readonly class PartyContactCards
{
    public function __construct(private Parties $parties, private TermDirectory $termes) {}

    /**
     * @param  list<string>  $ids
     * @return array<string, PartyContactCardData> par identifiant ; une partie inconnue est absente
     */
    public function of(array $ids): array
    {
        $parties = $this->parties->getMany(array_values(array_unique($ids)));

        if ($parties === []) {
            return [];
        }

        $points = ContactPoint::query()->whereIn('party_id', array_keys($parties))->where('is_primary', true)->get()->groupBy('party_id');
        $formes = $this->termes->findMany(
            array_values(array_filter(array_map(fn (Party $p): ?string => $p->legal_form_term_id, $parties))),
            VocabularyKey::LegalForm,
        );

        return array_map(function (Party $partie) use ($points, $formes): PartyContactCardData {
            $siens = $points->get($partie->id) ?? collect();
            $anonyme = $partie->isAnonymized();
            $forme = $partie->legal_form_term_id === null ? null : $formes[$partie->legal_form_term_id];

            return new PartyContactCardData(
                id: $partie->id,
                displayName: $partie->display_name,
                kind: $partie->kind,
                legalFormKey: $forme?->key,
                legalFormLabel: $forme?->label(),
                email: $anonyme ? null : $siens->first(fn (ContactPoint $c): bool => $c->type->value === 'email')?->value,
                phone: $anonyme ? null : $siens->first(fn (ContactPoint $c): bool => $c->type->value === 'phone')?->value,
                address: $anonyme ? null : $partie->address,
                isArchived: $partie->archived_at !== null,
            );
        }, $parties);
    }
}
