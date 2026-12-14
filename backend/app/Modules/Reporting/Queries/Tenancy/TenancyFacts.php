<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\NoticeRequestStatus;
use App\Modules\Leases\Enums\TermChangeReason;
use App\Modules\Messaging\Enums\ConversationKind;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Reporting\Data\LeaseFactData;
use App\Modules\Reporting\Data\NoticeRequestFactData;
use App\Modules\Reporting\Data\TenancyLineData;
use App\Modules\Reporting\Support\Reading;

/**
 * Faits non comptables des baux : comptes, dates, statuts et références, jamais un montant.
 */
final readonly class TenancyFacts
{
    public function __construct(private Reading $lecture, private TermDirectory $termes) {}

    /**
     * Baux non annulés, archivés compris ; un bail annulé ne se lit que par son identifiant.
     *
     * @param  list<string>|null  $ids
     * @return array<string, LeaseFactData> par identifiant de bail
     */
    public function leases(?array $ids = null): array
    {
        $requete = $this->lecture->table('leases');
        $requete = $ids === null ? $requete->where('status', '!=', LeaseStatus::Cancelled->value) : $requete->whereIn('id', $ids);
        $baux = [];

        foreach ($requete->get(['id', 'payment_method', 'duration_months', 'tacit_renewal', 'jurisdiction_data', 'signed_file_id', 'notice_given_by']) as $ligne) {
            $donnees = is_string($ligne->jurisdiction_data) ? json_decode($ligne->jurisdiction_data, true, 512, JSON_THROW_ON_ERROR) : null;

            /** @var array<string, mixed> $lues */
            $lues = is_array($donnees) ? $donnees : [];
            $baux[(string) $ligne->id] = new LeaseFactData(
                $ligne->payment_method === null ? null : (string) $ligne->payment_method,
                (int) $ligne->duration_months,
                (bool) $ligne->tacit_renewal,
                $lues,
                $ligne->signed_file_id !== null,
                $ligne->notice_given_by === null ? null : (string) $ligne->notice_given_by,
            );
        }

        return $baux;
    }

    /**
     * @param  list<string>  $leaseIds
     * @return array<string, list<TenancyLineData>> par identifiant de bail
     */
    public function lines(array $leaseIds): array
    {
        $lignes = [];

        foreach ($this->lecture->table('lease_parties')->whereIn('lease_id', $leaseIds)->orderBy('valid_from')->orderBy('id')
            ->get(['lease_id', 'party_id', 'role', 'valid_from', 'valid_to', 'guarantees_party_id']) as $l) {
            $lignes[(string) $l->lease_id][] = new TenancyLineData(
                (string) $l->lease_id,
                (string) $l->party_id,
                (string) $l->role,
                substr((string) $l->valid_from, 0, 10),
                $l->valid_to === null ? null : substr((string) $l->valid_to, 0, 10),
                $l->guarantees_party_id === null ? null : (string) $l->guarantees_party_id,
            );
        }

        return $lignes;
    }

    /**
     * @param  list<string>  $leaseIds
     * @return array<string, string> dernière révision de loyer (Y-m-d) par bail
     */
    public function lastRevisions(array $leaseIds): array
    {
        $dates = [];

        foreach ($this->lecture->table('lease_terms')->whereIn('lease_id', $leaseIds)->where('reason', TermChangeReason::Revision->value)
            ->groupBy('lease_id')->selectRaw('lease_id, max(valid_from) as le')->get() as $ligne) {
            $dates[(string) $ligne->lease_id] = substr((string) $ligne->le, 0, 10);
        }

        return $dates;
    }

    /**
     * Attestations d'assurance habitation rattachées à un bail, non remplacées : dernière fin de validité (null sans échéance).
     *
     * @param  list<string>  $leaseIds
     * @return array<string, ?string> les baux sans attestation sont absents
     */
    public function insurances(array $leaseIds): array
    {
        $types = array_map(fn ($terme): string => $terme->id, $this->termes->bySemanticKey(VocabularyKey::CertificateType, CertificateTypeSemantic::HomeInsurance->value));

        if ($types === []) {
            return [];
        }

        $couvertures = [];
        $pieces = $this->lecture->table('certificates', 'c')
            ->leftJoin('certificates as r', fn ($j) => $j->on('r.replaces_id', '=', 'c.id')->on('r.organization_id', '=', 'c.organization_id'))
            ->whereNull('r.id')->where('c.subject_type', 'lease')->whereIn('c.subject_id', $leaseIds)->whereIn('c.certificate_type_term_id', $types)
            ->get(['c.subject_id', 'c.expires_on']);

        foreach ($pieces as $piece) {
            $bail = (string) $piece->subject_id;
            $fin = $piece->expires_on === null ? null : substr((string) $piece->expires_on, 0, 10);
            $connue = array_key_exists($bail, $couvertures);
            $couvertures[$bail] = ! $connue ? $fin : ($fin === null || $couvertures[$bail] === null ? null : max($couvertures[$bail], $fin));
        }

        return $couvertures;
    }

    /**
     * Demandes de congé non retirées, de la plus ancienne à la plus récente.
     *
     * @return list<NoticeRequestFactData>
     */
    public function noticeRequests(): array
    {
        $demandes = $this->lecture->table('lease_notice_requests')
            ->where('status', '!=', NoticeRequestStatus::Withdrawn->value)
            ->orderBy('created_at')->orderBy('id')
            ->get(['id', 'lease_id', 'party_id', 'reason_key', 'requested_departure_on', 'earliest_departure_on', 'received_on', 'status', 'created_at']);

        return array_values($demandes->map(fn (object $d): NoticeRequestFactData => new NoticeRequestFactData(
            (string) $d->id,
            (string) $d->lease_id,
            (string) $d->party_id,
            (string) $d->reason_key,
            NoticeRequestStatus::from((string) $d->status),
            substr((string) $d->created_at, 0, 10),
            $d->received_on === null ? null : substr((string) $d->received_on, 0, 10),
            substr((string) $d->requested_departure_on, 0, 10),
            substr((string) $d->earliest_departure_on, 0, 10),
        ))->all());
    }

    /**
     * Parties sans aucune ligne de bail, ni mandant ni contact catégorisé : locataires saisis avant leur premier bail.
     *
     * @return list<string>
     */
    public function partiesWithoutLease(): array
    {
        $requete = $this->lecture->table('parties', 'p')->whereNull('p.archived_at')->whereNull('p.anonymized_at');

        foreach (['lease_parties' => 'party_id', 'party_contact_categories' => 'party_id', 'mandates' => 'mandant_party_id'] as $table => $colonne) {
            $requete->whereNotExists(fn ($q) => $q->selectRaw('1')->from("{$table} as x")
                ->whereColumn("x.{$colonne}", 'p.id')->whereColumn('x.organization_id', 'p.organization_id'));
        }

        return array_values($requete->pluck('p.id')->map(fn ($id): string => (string) $id)->all());
    }

    /**
     * Suivi du recouvrement des dossiers non clos : plan d'apurement en cours, procédure engagée.
     *
     * @return array<string, list<string>> par identifiant de bail
     */
    public function followUps(): array
    {
        $suivis = [];

        foreach ($this->lecture->table('recovery_cases')->where('status', 'in_plan')->pluck('lease_id') as $bail) {
            $suivis[(string) $bail][] = 'payment_plan';
        }

        $procedures = $this->lecture->table('recovery_cases', 'c')
            ->join('recovery_acts as a', fn ($j) => $j->on('a.case_id', '=', 'c.id')->on('a.organization_id', '=', 'c.organization_id'))
            ->whereIn('c.status', ['open', 'in_plan'])->whereIn('a.type', ['transmission', 'bailiff_action'])
            ->distinct()->pluck('c.lease_id');

        foreach ($procedures as $bail) {
            $suivis[(string) $bail][] = 'procedure';
        }

        return $suivis;
    }

    /**
     * Lots portant une annonce publiée.
     *
     * @param  list<string>  $unitIds
     * @return list<string>
     */
    public function publishedListingUnits(array $unitIds): array
    {
        return array_values($this->lecture->table('listings')->where('status', 'published')->whereIn('unit_id', $unitIds)
            ->pluck('unit_id')->map(fn ($id): string => (string) $id)->all());
    }

    /**
     * Échéances appelées d'un bail, hors annulées : nombre, soldées, et date du dernier encaissement imputé des soldées.
     *
     * @return array{total: int, paid: int, settled_on: array<string, string>}
     */
    public function installments(string $leaseId): array
    {
        $appelees = fn () => $this->lecture->table('installments', 'i')->where('i.lease_id', $leaseId)
            ->whereNotNull('i.issued_on')->where('i.status', '!=', InstallmentStatus::Cancelled->value);
        $soldees = [];
        $dates = $appelees()->where('i.status', InstallmentStatus::Paid->value)
            ->join('rent_payment_allocations as a', fn ($j) => $j->on('a.installment_id', '=', 'i.id')->on('a.organization_id', '=', 'i.organization_id'))
            ->join('rent_payments as p', fn ($j) => $j->on('p.id', '=', 'a.payment_id')->on('p.organization_id', '=', 'a.organization_id'))
            ->whereNull('a.reversed_at')
            ->groupBy('i.id', 'i.due_date')->orderByDesc('i.due_date')->limit(24)
            ->selectRaw('i.id as echeance, max(p.received_on) as le')->get();

        foreach ($dates as $ligne) {
            $soldees[(string) $ligne->echeance] = substr((string) $ligne->le, 0, 10);
        }

        return ['total' => $appelees()->count(), 'paid' => $appelees()->where('i.status', InstallmentStatus::Paid->value)->count(), 'settled_on' => $soldees];
    }

    /**
     * Documents non archivés de la bibliothèque rattachés à ces objets.
     *
     * @param  list<array{string, list<string>}>  $sujets  couples type et identifiants
     */
    public function documents(array $sujets): int
    {
        return $this->lecture->table('library_documents', 'd')
            ->join('stored_files as f', fn ($j) => $j->on('f.id', '=', 'd.stored_file_id')->on('f.organization_id', '=', 'd.organization_id'))
            ->whereNull('d.archived_at')
            ->where(function ($q) use ($sujets): void {
                foreach ($sujets as [$type, $ids]) {
                    $q->orWhere(fn ($s) => $s->where('f.subject_type', $type)->whereIn('f.subject_id', $ids));
                }
            })
            ->count();
    }

    /**
     * Fils de discussion avec ce tiers, hors échanges internes à l'équipe.
     */
    public function conversations(string $partyId): int
    {
        return $this->lecture->table('conversations')->where('party_id', $partyId)->where('kind', '!=', ConversationKind::Internal->value)->count();
    }

    public function inspections(string $leaseId): int
    {
        return $this->lecture->table('inspections')->where('lease_id', $leaseId)->count();
    }
}
