<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Queries;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Messaging\Enums\ConversationKind;
use App\Modules\Messaging\Enums\ConversationStatus;
use App\Modules\Messaging\Enums\MessageSide;
use App\Modules\Messaging\Models\ConversationMessage;
use App\Modules\Parties\PublicApi\PartyDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder as QueryBuilder;

/**
 * Indicateurs de la boîte avec les contreparties : sur les fils lisibles et non archivés par le compte, hors recherche et filtres.
 */
final readonly class InboxFigures
{
    public const int DELAI_SANS_REPONSE_HEURES = 48;

    public const int FENETRE_REPONSE_JOURS = 30;

    public function __construct(
        private InboxScope $perimetre,
        private PartyDirectory $parties,
        private LeaseDirectory $baux,
    ) {}

    /**
     * @param  list<ConversationKind>  $types
     * @return array<string, mixed>
     */
    public function of(array $types, string $compte, CarbonImmutable $maintenant): array
    {
        return [
            'unread' => $this->unread($types, $compte),
            'stale' => $this->stale($types, $compte, $maintenant->subHours(self::DELAI_SANS_REPONSE_HEURES)),
            'response_time' => $this->responseTime($types, $maintenant->subDays(self::FENETRE_REPONSE_JOURS)),
        ];
    }

    /**
     * @param  list<ConversationKind>  $types
     * @return array{total: int, tenant: int, owner: int}
     */
    private function unread(array $types, string $compte): array
    {
        $parType = ThreadScopes::unread(ThreadScopes::archived($this->perimetre->of($types), $compte, false), $compte)
            ->toBase()->selectRaw('conversations.kind, COUNT(*) AS total')->groupBy('conversations.kind')->pluck('total', 'kind');
        $tenant = (int) ($parType[ConversationKind::Tenant->value] ?? 0);
        $owner = (int) ($parType[ConversationKind::Owner->value] ?? 0);

        return ['total' => $tenant + $owner, 'tenant' => $tenant, 'owner' => $owner];
    }

    /**
     * Fils ouverts où la contrepartie attend une réponse depuis plus de 48 heures, comptées depuis son premier message resté sans réponse.
     *
     * @param  list<ConversationKind>  $types
     * @return array{count: int, oldest: array<string, mixed>|null}
     */
    private function stale(array $types, string $compte, CarbonImmutable $limite): array
    {
        $equipe = MessageSide::Staff->value;
        $enAttente = ThreadScopes::archived($this->perimetre->of($types), $compte, false)
            ->where('conversations.status', ConversationStatus::Open->value)
            ->whereExists(fn (QueryBuilder $m) => $m->from('conversation_messages as attente')
                ->selectRaw('1')
                ->whereColumn('attente.conversation_id', 'conversations.id')
                ->where('attente.author_side', '!=', $equipe)
                ->where('attente.sent_at', '<=', $limite->format('Y-m-d H:i:s.u'))
                ->whereNotExists(fn (QueryBuilder $r) => $r->from('conversation_messages as reponse')
                    ->selectRaw('1')
                    ->whereColumn('reponse.conversation_id', 'attente.conversation_id')
                    ->where('reponse.author_side', $equipe)
                    ->whereColumn('reponse.sent_at', '>=', 'attente.sent_at')));
        $total = (clone $enAttente)->count();
        $plusAncien = $total === 0 ? null : $enAttente->orderBy('conversations.last_message_at')->orderBy('conversations.id')->first();

        if ($plusAncien === null) {
            return ['count' => 0, 'oldest' => null];
        }

        $fiche = $plusAncien->party_id === null ? null : ($this->parties->contactCards([$plusAncien->party_id])[$plusAncien->party_id] ?? null);

        return ['count' => $total, 'oldest' => [
            'conversation_id' => $plusAncien->id,
            'party_name' => $fiche?->displayName,
            'lease' => $plusAncien->lease_id === null ? null : ['id' => $plusAncien->lease_id, 'reference' => $this->baux->find($plusAncien->lease_id)->reference],
        ]];
    }

    /**
     * Délai entre le premier message resté sans réponse et la réponse de l'équipe, les deux dans la fenêtre.
     *
     * @param  list<ConversationKind>  $types
     * @return array{average_minutes: int|null, replies_count: int, window_days: int}
     */
    private function responseTime(array $types, CarbonImmutable $depuis): array
    {
        $messages = ConversationMessage::query()
            ->whereIn('conversation_id', $this->perimetre->of($types)->select('conversations.id'))
            ->where('sent_at', '>=', $depuis->format('Y-m-d H:i:s.u'))
            ->orderBy('conversation_id')->orderBy('sent_at')->orderBy('id')
            ->toBase()->select(['conversation_id', 'author_side', 'sent_at']);
        $fil = null;
        $attente = null;
        $secondes = 0;
        $reponses = 0;

        foreach ($messages->cursor() as $message) {
            if ($message->conversation_id !== $fil) {
                [$fil, $attente] = [$message->conversation_id, null];
            }

            if ($message->author_side !== MessageSide::Staff->value) {
                $attente ??= CarbonImmutable::parse((string) $message->sent_at);

                continue;
            }

            if ($attente !== null) {
                $secondes += (int) $attente->diffInSeconds(CarbonImmutable::parse((string) $message->sent_at));
                $reponses++;
                $attente = null;
            }
        }

        return [
            'average_minutes' => $reponses === 0 ? null : (int) round($secondes / $reponses / 60),
            'replies_count' => $reponses,
            'window_days' => self::FENETRE_REPONSE_JOURS,
        ];
    }
}
