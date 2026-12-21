<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Reporting\Enums\AttestationType;

final readonly class NewAttestationData
{
    /**
     * @param  ?string  $periodStart  Y-m-d, attestation de loyer
     * @param  ?string  $periodEnd  Y-m-d, jour compris
     * @param  ?string  $asOf  Y-m-d, attestation de domicile
     */
    public function __construct(
        public string $leaseId,
        public AttestationType $type,
        public ?string $periodStart,
        public ?string $periodEnd,
        public ?string $asOf,
    ) {}

    public function fingerprint(): string
    {
        return hash('sha256', (string) json_encode([$this->leaseId, $this->type->value, $this->periodStart, $this->periodEnd, $this->asOf], JSON_THROW_ON_ERROR));
    }
}
