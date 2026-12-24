<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Support\ContractLocks;
use App\Modules\Maintenance\Support\Settings;
use Carbon\CarbonImmutable;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class AttachContractDocument
{
    private const array TYPES = ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'];

    public function __construct(
        private DocumentStore $documents,
        private ContractLocks $verrous,
    ) {}

    /**
     * Le type est lu sur le contenu, jamais sur l'extension ni sur le type annoncé. La pièce précédente reste stockée (conservation
     * légale) mais n'est plus rattachée au contrat.
     */
    public function handle(string $id, UploadedFile $fichier): SupplierContract
    {
        return DB::transaction(function () use ($id, $fichier): SupplierContract {
            $contrat = $this->verrous->contract($id);

            if (! $contrat->status->isEditable()) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            $chemin = $fichier->getRealPath();
            $type = $chemin === false ? null : (new \finfo(FILEINFO_MIME_TYPE))->file($chemin);

            if ($chemin === false || ! is_string($type) || ! in_array($type, self::TYPES, true)) {
                throw ErrorCode::FileInvalid->problem();
            }

            $stocke = $this->documents->store(
                FileSource::path($chemin),
                Str::limit(basename($fichier->getClientOriginalName()), 120, ''),
                FileCategory::Supporting,
                new DocumentSubject('supplier_contract', $contrat->id),
                CarbonImmutable::today()->addYears(Settings::accountingRetentionYears()),
            );

            $contrat->forceFill(['stored_file_id' => $stocke->id, 'lock_version' => $contrat->lock_version + 1])->save();

            return $contrat;
        });
    }
}
