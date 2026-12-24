<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\SettingsSection;
use Illuminate\Support\Carbon;

final readonly class SettingsEntryData
{
    /**
     * @param  array<string, mixed>  $values
     */
    public function __construct(
        public SettingsSection $section,
        public array $values,
        public ?Carbon $updatedAt,
    ) {}

    public function customized(): bool
    {
        return $this->updatedAt !== null;
    }
}
