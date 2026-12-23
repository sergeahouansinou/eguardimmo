<?php

declare(strict_types=1);

namespace App\Modules\Leases\Queries;

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

/**
 * Documents à signer d'un compte : seulement les siens, sur la fiche encore rattachée à son compte (ADR 0048). Une demande
 * d'un autre compte, d'une autre fiche ou d'une autre organisation n'existe pas : l'appelant répond 404 sans distinguer.
 */
final readonly class TenantSignatureRequests
{
    private const int RECENT_LIMIT = 50;

    public function __construct(private PartyLinks $liens) {}

    /**
     * Les demandes ouvertes d'abord (la plus ancienne en premier), puis les récentes closes.
     *
     * @return list<LeaseSignatureRequest>
     */
    public function all(string $userId): array
    {
        $demandes = $this->visible($userId)->orderByDesc('created_at')->orderByDesc('id')->limit(self::RECENT_LIMIT)->get()->all();
        $ouvertes = array_values(array_filter($demandes, fn (LeaseSignatureRequest $d): bool => $d->status === SignatureRequestStatus::Pending));
        $closes = array_values(array_filter($demandes, fn (LeaseSignatureRequest $d): bool => $d->status !== SignatureRequestStatus::Pending));

        return [...array_reverse($ouvertes), ...$closes];
    }

    public function find(string $userId, string $id): ?LeaseSignatureRequest
    {
        return Str::isUuid($id) ? $this->visible($userId)->whereKey($id)->first() : null;
    }

    /**
     * Statut effectif : une demande ouverte dont le délai est échu, ou dont le bail a changé depuis l'envoi, n'est plus à signer.
     *
     * @param  list<LeaseSignatureRequest>  $demandes
     * @return array<string, SignatureRequestStatus> par identifiant de demande
     */
    public function effectiveStatuses(array $demandes): array
    {
        $ouvertes = array_filter($demandes, fn (LeaseSignatureRequest $d): bool => $d->effectiveStatus() === SignatureRequestStatus::Pending);
        $baux = $ouvertes === [] ? collect() : AcrossOrganizations::query(Lease::class)->whereIn('id', array_values(array_unique(array_map(fn (LeaseSignatureRequest $d): string => $d->lease_id, $ouvertes))))->get()->keyBy('id');
        $statuts = [];

        foreach ($demandes as $demande) {
            $statut = $demande->effectiveStatus();
            $bail = $baux->get($demande->lease_id);

            if ($statut === SignatureRequestStatus::Pending && ($bail === null || $bail->lock_version !== $demande->lease_lock_version || $bail->status !== LeaseStatus::Draft || $bail->archived_at !== null)) {
                $statut = SignatureRequestStatus::Superseded;
            }

            $statuts[$demande->id] = $statut;
        }

        return $statuts;
    }

    /**
     * @return Builder<LeaseSignatureRequest>
     */
    private function visible(string $userId): Builder
    {
        $requete = AcrossOrganizations::query(LeaseSignatureRequest::class);
        $liens = $this->liens->linkedTo($userId);

        if ($liens === []) {
            return $requete->whereRaw('1 = 0');
        }

        return $requete
            ->where('signer_user_id', $userId)
            ->where(function (Builder $q) use ($liens): void {
                foreach ($liens as $lien) {
                    $q->orWhere(fn (Builder $paire) => $paire->where('organization_id', $lien->organizationId)->where('party_id', $lien->partyId));
                }
            });
    }
}
