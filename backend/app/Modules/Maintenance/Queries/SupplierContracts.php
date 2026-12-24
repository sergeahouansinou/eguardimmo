<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Maintenance\Data\ContractFilters;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Models\SupplierProfile;
use App\Modules\Organizations\Data\TeamMemberData;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Database\LikePattern;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Support\Str;

final readonly class SupplierContracts
{
    public function __construct(
        private PartyDirectory $parties,
        private UnitDirectory $biens,
        private MembershipDirectory $adhesions,
        private DocumentStore $documents,
    ) {}

    /**
     * @return CursorPaginator<int, SupplierContract>
     */
    public function page(ContractFilters $filtres): CursorPaginator
    {
        return SupplierContract::query()
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status?->value))
            ->when($filtres->supplierId !== null, fn (Builder $q) => $q->where('supplier_profile_id', $filtres->supplierId))
            ->when($filtres->search !== null, fn (Builder $q) => $this->searching($q, (string) $filtres->search))
            ->orderByDesc('id')
            ->cursorPaginate($filtres->perPage, cursor: $filtres->cursor === null ? null : Cursor::fromEncoded($filtres->cursor));
    }

    public function get(string $id): SupplierContract
    {
        return (Str::isUuid($id) ? SupplierContract::query()->whereKey($id)->first() : null) ?? throw ErrorCode::ContractNotFound->problem();
    }

    /**
     * Noms de fournisseurs, de biens, de créateurs et pièces jointes de plusieurs contrats, en un nombre fixe de requêtes.
     *
     * @param  iterable<SupplierContract>  $contrats
     */
    public function lookups(iterable $contrats): ContractLookups
    {
        $profils = $biens = $createurs = $fichiers = [];

        foreach ($contrats as $contrat) {
            $profils[$contrat->supplier_profile_id] = true;

            if ($contrat->property_id !== null) {
                $biens[$contrat->property_id] = true;
            }

            if ($contrat->created_by_user_id !== null) {
                $createurs[$contrat->created_by_user_id] = true;
            }

            if ($contrat->stored_file_id !== null) {
                $fichiers[$contrat->stored_file_id] = true;
            }
        }

        $fiches = $profils === [] ? [] : SupplierProfile::query()->whereIn('id', array_keys($profils))->get()->keyBy('id')->all();
        $parties = $fiches === [] ? [] : $this->parties->findMany(array_values(array_unique(array_map(fn (SupplierProfile $p): string => $p->party_id, $fiches))));
        $equipe = [];

        if ($createurs !== []) {
            foreach ($this->adhesions->activeTeam() as $membre) {
                $equipe[$membre->userId] = $this->nom($membre);
            }
        }

        return new ContractLookups(
            $fiches,
            $parties,
            $biens === [] ? [] : $this->biens->propertyNames(array_keys($biens)),
            $equipe,
            $fichiers === [] ? [] : $this->documents->findMany(array_keys($fichiers)),
        );
    }

    /**
     * @param  Builder<SupplierContract>  $requete
     */
    private function searching(Builder $requete, string $terme): void
    {
        $motif = LikePattern::contains($terme);
        $parties = $this->parties->idsMatching($terme, 500);
        $profils = $parties === [] ? [] : SupplierProfile::query()->whereIn('party_id', $parties)->pluck('id')->all();

        $requete->where(function (Builder $q) use ($motif, $profils): void {
            $q->whereRaw("LOWER(title) LIKE ? ESCAPE '!'", [$motif])->orWhereRaw("LOWER(reference) LIKE ? ESCAPE '!'", [$motif]);

            if ($profils !== []) {
                $q->orWhereIn('supplier_profile_id', $profils);
            }
        });
    }

    private function nom(TeamMemberData $membre): string
    {
        return trim("{$membre->firstName} {$membre->lastName}");
    }
}
