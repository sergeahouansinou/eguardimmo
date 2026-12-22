<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Models\OrganizationSetting;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class ResetOrganizationSettings
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Supprime les sections personnalisées : la lecture retombe sur les valeurs par défaut. Ne touche ni l'identité légale ni l'abonnement.
     *
     * @param  list<SettingsSection>  $sections
     */
    public function handle(array $sections): void
    {
        DB::transaction(function () use ($sections): void {
            $lignes = OrganizationSetting::query()->whereIn('section', array_map(fn (SettingsSection $s): string => $s->value, $sections))->lockForUpdate()->get();

            foreach ($lignes as $ligne) {
                $ligne->delete();
            }

            if ($lignes->isNotEmpty()) {
                $this->audit->handle('organizations.settings.reset', subject: $lignes->first(), metadata: ['sections' => $lignes->map(fn (OrganizationSetting $l): string => $l->section->value)->values()->all()]);
            }
        });
    }
}
