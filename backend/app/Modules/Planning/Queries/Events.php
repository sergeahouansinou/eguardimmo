<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Planning\Data\EventFilters;
use App\Modules\Planning\Data\EventViewData;
use App\Modules\Planning\Data\OccurrenceData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Enums\Recurrence;
use App\Modules\Planning\Models\PlanningEvent;
use App\Modules\Planning\Models\PlanningEventAttendee;
use App\Modules\Planning\Support\LinkLabels;
use App\Modules\Planning\Support\LinkSearch;
use App\Modules\Planning\Support\Occurrences;
use App\Modules\Planning\Support\PeopleNames;
use App\Modules\Planning\Support\Reminders;
use App\Shared\Database\LikePattern;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Events
{
    public const int FENETRE_MAX_JOURS = 62;

    public const int OCCURRENCES_MAX = 500;

    public function __construct(
        private PeopleNames $noms,
        private LinkLabels $libelles,
        private LinkSearch $recherche,
    ) {}

    public function get(string $id): PlanningEvent
    {
        return (Str::isUuid($id) ? PlanningEvent::query()->find($id) : null) ?? throw ErrorCode::EventNotFound->problem();
    }

    public function view(string $id): EventViewData
    {
        return $this->data($this->get($id));
    }

    public function data(PlanningEvent $evenement): EventViewData
    {
        $participants = PlanningEventAttendee::query()->where('event_id', $evenement->id)->orderBy('id')->get(['user_id', 'party_id']);

        return new EventViewData(
            $evenement->id,
            $evenement->kind,
            $evenement->title,
            $evenement->notes,
            $evenement->starts_on->toDateString(),
            $evenement->start_time === null ? null : substr($evenement->start_time, 0, 5),
            $evenement->timezone,
            $evenement->recurrence,
            $evenement->recurrence_until?->toDateString(),
            $evenement->reminder_offset_minutes,
            $evenement->property_id,
            $evenement->unit_id,
            $evenement->lease_id,
            array_values($participants->map(fn (PlanningEventAttendee $p): array => ['user_id' => $p->user_id, 'party_id' => $p->party_id])->all()),
            $evenement->created_by_user_id,
            $evenement->cancelled_at,
            $evenement->lock_version,
            $evenement->duration_minutes,
            $evenement->visit_status,
            $evenement->visit_report,
            $evenement->visit_reported_at,
            $evenement->prospect_name,
            $evenement->prospect_phone,
            $evenement->prospect_email,
        );
    }

    /**
     * Occurrences dans [from, to) des événements non annulés. Au-delà de 500 occurrences, la période est refusée plutôt que tronquée.
     *
     * @return list<OccurrenceData>
     */
    public function occurrences(CarbonImmutable $from, CarbonImmutable $to, EventFilters $filtres): array
    {
        if ($from->diffInDays($to) > self::FENETRE_MAX_JOURS) {
            throw ErrorCode::RangeTooWide->problem();
        }

        $requete = PlanningEvent::query()
            ->whereNull('cancelled_at')
            ->when($filtres->kind !== null, fn (Builder $q) => $q->where('kind', $filtres->kind?->value))
            ->when($filtres->visitStatus !== null, fn (Builder $q) => $q->where('visit_status', $filtres->visitStatus?->value))
            ->when($filtres->propertyId !== null, fn (Builder $q) => $q->where('property_id', $filtres->propertyId))
            ->when($filtres->unitId !== null, fn (Builder $q) => $q->where('unit_id', $filtres->unitId))
            ->when($filtres->collaboratorUserId !== null, fn (Builder $q) => $q->where(fn (Builder $c) => $c->where('created_by_user_id', $filtres->collaboratorUserId)
                ->orWhereIn('id', PlanningEventAttendee::query()->select('event_id')->where('user_id', $filtres->collaboratorUserId))))
            ->where('starts_on', '<', $to->toDateString())
            ->where(function (Builder $q) use ($from): void {
                $q->where(fn (Builder $s) => $s->where('recurrence', Recurrence::None->value)->where('starts_on', '>=', $from->toDateString()))
                    ->orWhere(fn (Builder $r) => $r->where('recurrence', '!=', Recurrence::None->value)
                        ->where(fn (Builder $u) => $u->whereNull('recurrence_until')->orWhere('recurrence_until', '>=', $from->toDateString())));
            });

        if ($filtres->search !== null) {
            $this->searching($requete, $filtres, $from);
        }

        $retenues = [];

        foreach ($requete->orderBy('starts_on')->orderBy('id')->cursor() as $evenement) {
            $debut = CarbonImmutable::parse($evenement->starts_on->toDateString(), 'UTC');
            $fin = $evenement->recurrence_until === null ? null : CarbonImmutable::parse($evenement->recurrence_until->toDateString(), 'UTC');

            foreach (Occurrences::between($debut, $evenement->recurrence, $fin, $from, $to, self::OCCURRENCES_MAX) as $date) {
                $retenues[] = [$evenement, $date->toDateString()];

                if (count($retenues) > self::OCCURRENCES_MAX) {
                    throw ErrorCode::RangeTooWide->problem();
                }
            }
        }

        $liste = $this->labelled($retenues);
        usort($liste, fn (OccurrenceData $a, OccurrenceData $b): int => [$a->occurrenceOn, $a->startTime ?? '', $a->eventId] <=> [$b->occurrenceOn, $b->startTime ?? '', $b->eventId]);

        return $liste;
    }

    /**
     * @param  list<array{PlanningEvent, string}>  $retenues
     * @return list<OccurrenceData>
     */
    private function labelled(array $retenues): array
    {
        if ($retenues === []) {
            return [];
        }

        $evenements = array_map(fn (array $retenue): PlanningEvent => $retenue[0], $retenues);
        $libelles = $this->libelles->of(
            array_map(fn (PlanningEvent $e): ?string => $e->unit_id, $evenements),
            array_map(fn (PlanningEvent $e): ?string => $e->property_id, $evenements),
            array_map(fn (PlanningEvent $e): ?string => $e->lease_id, $evenements),
            CarbonImmutable::now(),
        );
        $participants = $this->attendees(array_values(array_unique(array_map(fn (PlanningEvent $e): string => $e->id, $evenements))));

        return array_map(function (array $retenue) use ($libelles, $participants): OccurrenceData {
            [$evenement, $date] = $retenue;
            $horodate = $evenement->start_time !== null && $evenement->timezone !== null;

            return new OccurrenceData(
                $evenement->id,
                $date,
                $evenement->kind,
                $evenement->title,
                $evenement->start_time === null ? null : substr($evenement->start_time, 0, 5),
                $evenement->timezone,
                $horodate ? Reminders::startsAt($date, (string) $evenement->start_time, (string) $evenement->timezone) : null,
                $evenement->recurrence,
                $evenement->property_id,
                $evenement->unit_id,
                $evenement->lease_id,
                $evenement->property_id === null ? null : ($libelles->properties[$evenement->property_id] ?? null),
                $evenement->unit_id === null ? null : ($libelles->units[$evenement->unit_id]->reference ?? null),
                $participants[$evenement->id] ?? [],
                $evenement->lease_id === null ? [] : ($libelles->tenants[$evenement->lease_id] ?? []),
                $evenement->duration_minutes,
                $evenement->visit_status,
                $evenement->prospect_name,
            );
        }, $retenues);
    }

    /**
     * @param  list<string>  $eventIds
     * @return array<string, list<array{user_id: string|null, party_id: string|null, name: string|null}>>
     */
    private function attendees(array $eventIds): array
    {
        $lignes = PlanningEventAttendee::query()->whereIn('event_id', $eventIds)->orderBy('id')->get(['event_id', 'user_id', 'party_id']);

        if ($lignes->isEmpty()) {
            return [];
        }

        $equipe = $this->noms->team();
        $fiches = $this->noms->parties(array_values(array_filter($lignes->pluck('party_id')->all())));
        $resultat = [];

        foreach ($lignes as $ligne) {
            $nom = $ligne->user_id !== null ? ($equipe[$ligne->user_id] ?? '') : ($fiches[$ligne->party_id] ?? '');
            $resultat[$ligne->event_id][] = ['user_id' => $ligne->user_id, 'party_id' => $ligne->party_id, 'name' => $nom === '' ? null : $nom];
        }

        return $resultat;
    }

    /**
     * @param  Builder<PlanningEvent>  $requete
     */
    private function searching(Builder $requete, EventFilters $filtres, CarbonImmutable $from): void
    {
        $terme = (string) $filtres->search;
        $dans = $filtres->searchIn;
        $portee = (clone $requete);
        $biens = in_array($dans, ['all', 'property'], true) ? $this->recherche->properties(clone $portee, $terme) : ['units' => [], 'properties' => []];
        $baux = [];
        $avecPersonne = [];

        if (in_array($dans, ['all', 'person'], true)) {
            $baux = $this->recherche->leasesOfTenants(clone $portee, $terme, CarbonImmutable::now());
            $presents = $this->attendees(array_values((clone $portee)->pluck('id')->all()));
            $avecPersonne = array_keys(array_filter($presents, fn (array $liste): bool => ListWindow::found(array_column($liste, 'name'), $terme)));
        }

        $requete->where(function (Builder $q) use ($dans, $terme, $biens, $baux, $avecPersonne): void {
            $q->whereIn('lease_id', $baux)->orWhereIn('unit_id', $biens['units'])->orWhereIn('property_id', $biens['properties'])->orWhereIn('id', $avecPersonne);

            if (in_array($dans, ['all', 'title'], true)) {
                $q->orWhereRaw("LOWER(title) LIKE ? ESCAPE '!'", [LikePattern::contains($terme)]);
            }
        });
    }
}
