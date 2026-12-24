<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\SettingsEntryData;
use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Models\OrganizationSetting;
use App\Modules\Organizations\Queries\OrganizationSettings;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class UpdateOrganizationSetting
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Remplace toute la section. Le journal ne garde que le nom de la section et des champs modifiés : les valeurs (IBAN) restent hors de `metadata`.
     *
     * @param  array<string, mixed>  $valeurs
     */
    public function handle(SettingsSection $section, array $valeurs): SettingsEntryData
    {
        try {
            return DB::transaction(fn (): SettingsEntryData => $this->write($section, $valeurs));
        } catch (UniqueConstraintViolationException) {
            return DB::transaction(fn (): SettingsEntryData => $this->write($section, $valeurs));
        }
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    private function write(SettingsSection $section, array $valeurs): SettingsEntryData
    {
        $ligne = OrganizationSetting::query()->where('section', $section->value)->lockForUpdate()->first();
        $avant = OrganizationSettings::entry($section, $ligne)->values;
        $ligne ??= new OrganizationSetting(['section' => $section]);
        $ligne->payload = $valeurs;
        $ligne->save();

        $champs = array_keys(array_filter($valeurs, fn (mixed $valeur, string $cle): bool => ($avant[$cle] ?? null) !== $valeur, ARRAY_FILTER_USE_BOTH));

        if ($ligne->wasRecentlyCreated || $champs !== []) {
            $this->audit->handle('organizations.settings.updated', subject: $ligne, metadata: ['section' => $section->value, 'fields' => $champs]);
        }

        return OrganizationSettings::entry($section, $ligne);
    }
}
