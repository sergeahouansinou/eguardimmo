<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\LibraryKind;

final readonly class LegacyFile
{
    public function __construct(
        public string $table,
        public int|string $id,
        public string $target,
        public ?string $organizationId,
        public string $name,
        public LibraryKind $kind,
        public ?DocumentSubject $subject,
        public ?string $createdAt = null,
    ) {}
}
