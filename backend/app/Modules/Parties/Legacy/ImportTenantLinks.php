<?php

declare(strict_types=1);

namespace App\Modules\Parties\Legacy;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Enums\PartyKind;
use App\Modules\Parties\Models\Party;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use stdClass;

/**
 * Rattachement des comptes aux fiches à partir du seul lien explicite `tenants.user_id`, jamais d'une adresse (ADR 0024).
 */
final readonly class ImportTenantLinks
{
    public function __construct(
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $import->source('tenants')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            $import->once('tenants', (int) $ligne->id, 'account_link', fn (): ?string => $this->rattacher($import, $ligne));
        });
    }

    private function rattacher(LegacyImport $import, stdClass $ancien): ?string
    {
        $ancienId = (int) $ancien->id;
        $rejet = fn (string $motif): null => $import->reject('tenants', $ancienId, 'account_link', $motif);
        $organisation = $import->find('agencies', (int) $ancien->agency_id, 'organization');
        $fiche = $import->find('tenants', $ancienId, 'party');

        if ($organisation === null || $fiche === null) {
            return $rejet('fiche non reprise');
        }

        $compte = User::query()->find($import->find('users', (int) $ancien->user_id, 'user'));

        if ($compte === null) {
            return $rejet('compte non repris ou supprimé');
        }

        return $this->contexte->run($organisation, function () use ($import, $ancienId, $fiche, $compte, $rejet): ?string {
            $partie = Party::query()->whereKey($fiche)->lockForUpdate()->first();

            if ($partie === null) {
                return $rejet('fiche non reprise');
            }

            if ($partie->kind !== PartyKind::Person) {
                return $rejet('société : l\'espace locataire est réservé aux personnes');
            }

            if ($partie->archived_at !== null || $partie->isAnonymized()) {
                return $rejet('fiche archivée ou anonymisée');
            }

            if ($partie->user_id === $compte->id) {
                return $partie->id;
            }

            if ($partie->user_id !== null) {
                return $rejet('fiche déjà rattachée à un autre compte');
            }

            if (Party::query()->where('user_id', $compte->id)->exists()) {
                return $rejet('compte déjà rattaché à une autre fiche de l\'organisation');
            }

            if ($compte->email_verified_at === null) {
                $import->anomaly('tenants', $ancienId, 'fiche rattachée à un compte dont l\'adresse n\'est pas confirmée');
            }

            $partie->timestamps = false;
            $partie->forceFill(['user_id' => $compte->id])->saveQuietly();

            $this->audit->handle(
                'parties.tenant_access.linked',
                metadata: ['source' => 'legacy_import', 'legacy_id' => $ancienId],
                subject: $partie,
            );

            return $partie->id;
        });
    }
}
