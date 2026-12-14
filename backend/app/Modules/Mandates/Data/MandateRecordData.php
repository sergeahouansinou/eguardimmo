<?php

declare(strict_types=1);

namespace App\Modules\Mandates\Data;

use App\Modules\Mandates\Enums\MandateStatus;

final readonly class MandateRecordData
{
    /**
     * @param  string  $endsOn  premier jour qui n'est plus couvert
     * @param  list<array{unit_id: string, valid_from: string, valid_to: string|null}>  $units  fin exclue
     * @param  list<MandateFeeTermData>  $terms  du plus ancien au plus récent
     * @param  list<string>  $amendedOn  dates d'effet des avenants
     */
    public function __construct(
        public string $id,
        public string $reference,
        public string $mandantPartyId,
        public MandateStatus $status,
        public string $startsOn,
        public string $endsOn,
        public bool $tacitRenewal,
        public int $noticeMonths,
        public string $currency,
        public ?string $signedOn,
        public ?string $signedFileId,
        public ?string $noticeGivenOn,
        public bool $isArchived,
        public array $units,
        public array $terms,
        public array $amendedOn,
    ) {}
}
