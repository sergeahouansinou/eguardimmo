<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Data\SettingsEntryData;
use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Models\OrganizationSetting;
use App\Modules\Organizations\Support\SettingsSchema;

final class OrganizationSettings
{
    /**
     * @return list<SettingsEntryData>
     */
    public function all(): array
    {
        $lignes = OrganizationSetting::query()->get()->keyBy(fn (OrganizationSetting $l): string => $l->section->value);

        return array_map(
            fn (SettingsSection $section): SettingsEntryData => self::entry($section, $lignes->get($section->value)),
            SettingsSection::cases(),
        );
    }

    public function find(SettingsSection $section): SettingsEntryData
    {
        return self::entry($section, OrganizationSetting::query()->where('section', $section->value)->first());
    }

    /**
     * Les clés absentes d'un enregistrement ancien reprennent leur valeur par défaut ; les clés inconnues sont ignorées.
     */
    public static function entry(SettingsSection $section, ?OrganizationSetting $ligne): SettingsEntryData
    {
        $defauts = SettingsSchema::defaults($section);
        $valeurs = $ligne === null ? $defauts : array_replace_recursive($defauts, array_intersect_key($ligne->payload, $defauts));

        return new SettingsEntryData($section, $valeurs, $ligne?->updated_at);
    }
}
