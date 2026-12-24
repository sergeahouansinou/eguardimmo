<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Documents\Data\StoredFileData;

/**
 * Ce que la fiche affiche en plus de l'agrégat, lu auprès des autres modules.
 */
final readonly class InterventionSheetData
{
    /**
     * @param  array{line1: string, line2?: string|null, postal_code: string, city: string, country: string}|null  $address
     * @param  array{id: string, reference: string}|null  $mandate
     * @param  list<array{id: string, name: string, phone: string|null, email: string|null, lease_id: string}>  $tenants  locataires en place ce jour
     * @param  array{name: string, phone: string|null, email: string|null}|null  $supplierContact
     * @param  array<string, StoredFileData>  $files  par identifiant de fichier stocké
     */
    public function __construct(
        public ?array $address,
        public ?array $mandate,
        public array $tenants,
        public ?array $supplierContact,
        public array $files,
    ) {}
}
