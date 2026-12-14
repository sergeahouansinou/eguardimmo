<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Queries;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Data\LeaseUnitData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Messaging\Data\InboxFilters;
use App\Modules\Messaging\Enums\ConversationKind;
use App\Modules\Messaging\Models\Conversation;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Shared\Database\LikePattern;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

/**
 * Fils avec une contrepartie que le compte peut lire, restreints par la recherche et le mandant. Les noms et les rattachements
 * appartiennent à d'autres modules : ils se résolvent sur les seules fiches et les seuls baux cités par des fils.
 */
final readonly class InboxScope
{
    public function __construct(
        private PartyDirectory $parties,
        private LeaseDirectory $baux,
        private MandateDirectory $mandats,
    ) {}

    /**
     * @param  list<ConversationKind>  $types  types que le compte peut lire
     * @return Builder<Conversation>
     */
    public function of(array $types): Builder
    {
        return Conversation::query()->whereIn('conversations.kind', array_map(fn (ConversationKind $t): string => $t->value, $types));
    }

    /**
     * @param  list<ConversationKind>  $types
     * @return Builder<Conversation>
     */
    public function filtered(array $types, InboxFilters $filtres): Builder
    {
        $requete = $this->of($types);

        if ($filtres->search !== null) {
            $terme = $filtres->search;
            $nommes = $this->named($types, $terme);
            $requete->where(fn (Builder $q) => $q->whereRaw("LOWER(conversations.subject) LIKE ? ESCAPE '!'", [LikePattern::contains($terme)])
                ->orWhereIn('conversations.party_id', $nommes));
        }

        if ($filtres->mandantPartyId !== null) {
            $mandant = $filtres->mandantPartyId;
            $locations = $this->leasesOf($types, $mandant);
            $requete->where(fn (Builder $q) => $q
                ->where(fn (Builder $s) => $s->where('conversations.kind', ConversationKind::Owner->value)->where('conversations.party_id', $mandant))
                ->orWhereIn('conversations.lease_id', $locations));
        }

        return $requete;
    }

    /**
     * @param  list<ConversationKind>  $types
     * @return list<string>
     */
    private function named(array $types, string $terme): array
    {
        $ids = array_values($this->of($types)->whereNotNull('party_id')->toBase()->distinct()->pluck('party_id')->all());
        $fiches = $ids === [] ? [] : $this->parties->contactCards($ids);

        return array_keys(array_filter($fiches, fn ($fiche): bool => ListWindow::found([$fiche->displayName], $terme)));
    }

    /**
     * Baux cités par des fils dont un lot est aujourd'hui sous mandat de ce mandant.
     *
     * @param  list<ConversationKind>  $types
     * @return list<string>
     */
    private function leasesOf(array $types, string $mandant): array
    {
        $ids = array_values($this->of($types)->whereNotNull('lease_id')->toBase()->distinct()->pluck('lease_id')->all());

        if ($ids === []) {
            return [];
        }

        $baux = $this->baux->findMany($ids);
        $lotsDe = fn (LeaseData $bail): array => array_map(fn (LeaseUnitData $l): string => $l->unitId, $bail->units);
        $lots = array_values(array_unique(array_merge(...array_map($lotsDe, $baux))));
        $couvertures = $this->mandats->coveringUnits($lots, CarbonImmutable::today());
        $duMandant = array_keys(array_filter($couvertures, fn ($couverture): bool => $couverture->mandantPartyId === $mandant));

        return array_values(array_map(
            fn (LeaseData $bail): string => $bail->id,
            array_filter($baux, fn (LeaseData $bail): bool => array_intersect($lotsDe($bail), $duMandant) !== []),
        ));
    }
}
