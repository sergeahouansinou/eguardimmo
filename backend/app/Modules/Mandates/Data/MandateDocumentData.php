<?php

declare(strict_types=1);

namespace App\Modules\Mandates\Data;

use App\Modules\Mandates\Enums\MandateDocumentKind;

final readonly class MandateDocumentData
{
    public function __construct(
        public string $id,
        public string $mandateId,
        public string $storedFileId,
        public MandateDocumentKind $kind,
        public string $createdOn,
        public bool $isShared,
    ) {}
}
