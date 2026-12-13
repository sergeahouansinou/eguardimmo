<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Legacy;

use App\Modules\Organizations\Support\OrganizationLogo;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Facades\DB;

/**
 * Le logo d'agence de l'ancienne plateforme, déjà classé en bibliothèque par la reprise des fichiers, devient le logo de
 * l'organisation tant qu'elle n'en a pas déposé un. Seules les images servables (JPEG, PNG, WebP) sont retenues.
 */
final class ImportLogos
{
    public function handle(LegacyImport $import): void
    {
        $logos = DB::table('legacy_mappings')
            ->join('library_documents', 'library_documents.id', '=', 'legacy_mappings.target_id')
            ->join('stored_files', 'stored_files.id', '=', 'library_documents.stored_file_id')
            ->where('legacy_mappings.source_table', 'agencies')
            ->where('legacy_mappings.target', 'logo_document')
            ->whereIn('stored_files.mime_type', OrganizationLogo::TYPES)
            ->orderBy('legacy_mappings.source_id')
            ->get(['legacy_mappings.source_id', 'stored_files.id as file_id', 'stored_files.organization_id']);

        foreach ($logos as $logo) {
            $organisation = $import->find('agencies', (string) $logo->source_id, 'organization');

            if ($organisation === null || $organisation !== $logo->organization_id) {
                $import->anomaly('agencies', (string) $logo->source_id, 'Logo rattaché à une autre organisation que l\'agence : ignoré.');

                continue;
            }

            DB::table('organizations')->where('id', $organisation)->whereNull('logo_file_id')->update(['logo_file_id' => $logo->file_id]);
        }
    }
}
