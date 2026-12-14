<?php

declare(strict_types=1);

namespace App\Modules\Documents\Queries;

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Documents\Data\CertificateFilters;
use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\CertificateState;
use App\Modules\Documents\Enums\ErrorCode;
use App\Modules\Documents\Models\Certificate;
use App\Modules\Documents\Support\CertificateTypes;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\Pagination\CursorPaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Certificates
{
    private const int ALERTS = 5;

    public function __construct(private CertificateTypes $types, private TermDirectory $referentiel) {}

    /**
     * @return CursorPaginator<int, Certificate>
     */
    public function list(CertificateFilters $filtres, int $parPage): CursorPaginator
    {
        $requete = Certificate::query()->with('replacement:id,replaces_id')->orderByDesc('id');

        if ($filtres->subject !== null) {
            $requete->where('subject_type', $filtres->subject->type)->where('subject_id', $filtres->subject->id);
        }

        if ($filtres->certificateTypeTermId !== null) {
            $requete->where('certificate_type_term_id', $filtres->certificateTypeTermId);
        }

        if (! $filtres->includeReplaced) {
            $requete->whereDoesntHave('replacement');
        }

        if ($filtres->state !== null) {
            $this->filterByState($requete, $filtres->state);
        }

        if ($filtres->expiresFrom !== null) {
            $requete->where('expires_on', '>=', $filtres->expiresFrom);
        }

        if ($filtres->expiresTo !== null) {
            $requete->where('expires_on', '<', $filtres->expiresTo);
        }

        return $requete->cursorPaginate($parPage);
    }

    /**
     * Indicateurs des pièces non remplacées, de tout l'objet demandé ou de toute l'organisation.
     *
     * @return array{total: int, with_file: int, valid: int, to_renew: int, expired: int, professional_card_valid: bool, next_expiry: Certificate|null, alerts: list<Certificate>}
     */
    public function summary(?DocumentSubject $sujet, CarbonImmutable $jour): array
    {
        $courantes = function () use ($sujet): Builder {
            $requete = Certificate::query()->whereDoesntHave('replacement');

            return $sujet === null ? $requete : $requete->where('subject_type', $sujet->type)->where('subject_id', $sujet->id);
        };
        $compter = function (CertificateState $etat) use ($courantes): int {
            $requete = $courantes();
            $this->filterByState($requete, $etat);

            return $requete->count();
        };
        $cartes = array_map(fn ($terme): string => $terme->id, $this->referentiel->bySemanticKey(VocabularyKey::CertificateType, CertificateTypeSemantic::ProfessionalCard->value));
        $carte = $courantes()->whereIn('certificate_type_term_id', $cartes)
            ->where(fn (Builder $q) => $q->whereNull('expires_on')->orWhere('expires_on', '>=', $jour->toDateString()));
        $alertes = $courantes()->with('replacement:id,replaces_id')->where(function (Builder $q): void {
            $q->where(fn (Builder $expirees) => $this->filterByState($expirees, CertificateState::Expired))
                ->orWhere(fn (Builder $proches) => $this->filterByState($proches, CertificateState::ToRenew));
        });

        return [
            'total' => $courantes()->count(),
            'with_file' => $courantes()->whereNotNull('stored_file_id')->count(),
            'valid' => $compter(CertificateState::Valid),
            'to_renew' => $compter(CertificateState::ToRenew),
            'expired' => $compter(CertificateState::Expired),
            'professional_card_valid' => $carte->exists(),
            'next_expiry' => $courantes()->with('replacement:id,replaces_id')->where('expires_on', '>=', $jour->toDateString())->orderBy('expires_on')->orderBy('id')->first(),
            'alerts' => array_values($alertes->orderBy('expires_on')->orderBy('id')->limit(self::ALERTS)->get()->all()),
        ];
    }

    /**
     * La pièce, celles qu'elle a remplacées et celles qui la remplacent, de la plus récente à la plus ancienne.
     *
     * @return list<Certificate>
     */
    public function history(string $id): array
    {
        $piece = $this->get($id);
        $famille = Certificate::query()->where('subject_type', $piece->subject_type)->where('subject_id', $piece->subject_id)
            ->where('certificate_type_term_id', $piece->certificate_type_term_id)->with('replacement:id,replaces_id')->get();
        $parId = $famille->keyBy('id');
        $successeurs = $famille->whereNotNull('replaces_id')->keyBy('replaces_id');
        $tete = $piece->id;

        $vues = [$tete => true];

        while (($suivante = $successeurs->get($tete)) !== null && ! isset($vues[$suivante->id])) {
            $tete = $suivante->id;
            $vues[$tete] = true;
        }

        $chaine = [];

        for ($courante = $parId->get($tete); $courante !== null && ! isset($chaine[$courante->id]); $courante = $courante->replaces_id === null ? null : $parId->get($courante->replaces_id)) {
            $chaine[$courante->id] = $courante;
        }

        return array_values($chaine);
    }

    public function get(string $id): Certificate
    {
        return (Str::isUuid($id) ? Certificate::query()->with('replacement:id,replaces_id')->find($id) : null)
            ?? throw ErrorCode::CertificateNotFound->problem();
    }

    /**
     * Le délai de rappel vient du type (module Catalog) : on regroupe les types de l'organisation par délai pour exprimer l'état en SQL.
     *
     * @param  Builder<Certificate>  $requete
     */
    private function filterByState(Builder $requete, CertificateState $etat): void
    {
        $aujourdhui = now()->toImmutable()->startOfDay();
        $jour = $aujourdhui->toDateString();

        if ($etat === CertificateState::Expired) {
            $requete->where('expires_on', '<', $jour);

            return;
        }

        $aRenouveler = function (Builder $q) use ($aujourdhui): void {
            foreach ($this->typesParDelai() as $delai => $ids) {
                $q->orWhere(fn (Builder $groupe): Builder => $groupe
                    ->whereIn('certificate_type_term_id', $ids)
                    ->where('expires_on', '<=', $aujourdhui->addDays($delai)->toDateString()));
            }
        };

        if ($etat === CertificateState::ToRenew) {
            $requete->where('expires_on', '>=', $jour)->where(fn (Builder $q) => $q->where($aRenouveler)->orWhereRaw('1 = 0'));

            return;
        }

        $requete->where(fn (Builder $q) => $q
            ->whereNull('expires_on')
            ->orWhere(fn (Builder $q2) => $q2->where('expires_on', '>=', $jour)->whereNot($aRenouveler)));
    }

    /**
     * @return array<int, list<string>>
     */
    private function typesParDelai(): array
    {
        $groupes = [];

        foreach (Certificate::query()->distinct()->pluck('certificate_type_term_id') as $id) {
            $groupes[$this->types->reminderDays($this->types->find((string) $id))][] = (string) $id;
        }

        return $groupes;
    }
}
