<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Documents\Data\StoredFileData;
use App\Modules\Maintenance\Models\SupplierProfile;
use App\Modules\Parties\Data\PartyData;

final readonly class ContractLookups
{
    /**
     * @param  array<string, SupplierProfile>  $profiles  par identifiant de profil
     * @param  array<string, PartyData>  $parties  par identifiant de partie
     * @param  array<string, string>  $properties  noms par identifiant de bien
     * @param  array<string, string>  $creators  noms par identifiant de compte
     * @param  array<string, StoredFileData>  $files  par identifiant de fichier
     */
    public function __construct(
        public array $profiles,
        public array $parties,
        public array $properties,
        public array $creators,
        public array $files,
    ) {}
}
