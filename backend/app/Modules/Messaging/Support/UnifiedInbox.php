<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Messaging\Data\InboxFilters;
use App\Modules\Messaging\Enums\ConversationKind;
use App\Modules\Messaging\Http\Resources\Organization\ExternalThreadResource;
use App\Modules\Messaging\Models\Conversation;
use App\Modules\Messaging\Queries\InboxFigures;
use App\Modules\Messaging\Queries\InboxScope;
use App\Modules\Messaging\Queries\StaffThreads;
use App\Modules\Messaging\Queries\ThreadScopes;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Parties\Enums\PartyKind;
use App\Modules\Parties\PublicApi\PartyDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;

/**
 * Boîte unique des fils avec les locataires et les mandants. Les droits de lecture sont ceux de `StaffAccess`, type par type.
 */
final readonly class UnifiedInbox
{
    public function __construct(
        private StaffAccess $acces,
        private InboxScope $perimetre,
        private InboxFigures $indicateurs,
        private ThreadLookupsBuilder $lookups,
        private PartyDirectory $parties,
    ) {}

    public function list(User $user, InboxFilters $filtres): JsonResponse
    {
        $types = $this->readable($user, $filtres->tab);
        $base = ThreadScopes::archived($this->perimetre->filtered($types, $filtres), $user->id, false);
        $requete = ThreadScopes::withReadState($this->tab(clone $base, $filtres->tab, $user->id), $user->id, StaffThreads::AUTRES_COTES);

        $page = $requete
            ->orderByDesc('conversations.last_message_at')
            ->orderByDesc('conversations.id')
            ->paginate($filtres->perPage, ['conversations.*'], 'page', $filtres->page);

        /** @var list<Conversation> $fils */
        $fils = array_values($page->items());
        $lookups = $this->lookups->for($fils, true);
        $ids = array_values(array_filter(array_map(fn (Conversation $f): ?string => $f->party_id, $fils)));
        $fiches = $ids === [] ? [] : $this->parties->contactCards(array_values(array_unique($ids)));

        $lignes = array_map(fn (Conversation $f): array => [
            ...(new ExternalThreadResource(['conversation' => $f, 'lookups' => $lookups, 'viewer' => $user->id]))->resolve(),
            'party_type' => isset($fiches[$f->party_id]) ? $this->type($fiches[$f->party_id]) : null,
        ], $fils);

        $compter = fn (string $onglet): int => $this->tab(clone $base, $onglet, $user->id)->count();

        return response()->json([
            'data' => $lignes,
            'meta' => [
                'page' => $page->currentPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
                'last_page' => $page->lastPage(),
                'tabs' => ['all' => $compter('all'), 'unread' => $compter('unread'), 'owner' => $compter('owner'), 'tenant' => $compter('tenant')],
                'kpis' => $this->indicateurs->of($this->readable($user, 'all'), $user->id, CarbonImmutable::now()),
            ],
        ]);
    }

    /**
     * @return list<ConversationKind>
     */
    private function readable(User $user, string $onglet): array
    {
        $this->acces->assertExternal($user, $onglet === 'owner' ? ConversationKind::Owner : ConversationKind::Tenant);

        return $this->acces->canReadExternal($user, ConversationKind::Owner)
            ? [ConversationKind::Tenant, ConversationKind::Owner]
            : [ConversationKind::Tenant];
    }

    /**
     * @param  Builder<Conversation>  $requete
     * @return Builder<Conversation>
     */
    private function tab(Builder $requete, string $onglet, string $compte): Builder
    {
        return match ($onglet) {
            'unread' => ThreadScopes::unread($requete, $compte),
            'owner', 'tenant' => $requete->where('conversations.kind', $onglet),
            default => $requete,
        };
    }

    private function type(PartyContactCardData $fiche): string
    {
        return match (true) {
            $fiche->kind === PartyKind::Person => 'individual',
            $fiche->legalFormKey === 'joint_ownership' => 'joint_ownership',
            $fiche->legalFormKey === 'sci', $fiche->legalFormKey === 'sc' => 'civil_company',
            default => 'company',
        };
    }
}
