<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Legacy;

use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\SuspensionReason;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Support\OrganizationTimezone;
use App\Shared\Audit\RecordAudit;
use App\Shared\Countries\CountryRegistry;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use stdClass;

final readonly class ImportOrganizations
{
    private const int NOM_MAX = 160;

    public function __construct(private RecordAudit $audit) {}

    public function handle(LegacyImport $import): void
    {
        $pays = $import->source('countries')->pluck('iso', 'id')->all();
        $parTitulaire = [];

        $import->source('agencies')->orderBy('id')->each(function (object $ligne) use ($import, $pays, &$parTitulaire): void {
            /** @var stdClass $ligne */
            $organisation = $import->once('agencies', (int) $ligne->id, 'organization', fn (): ?string => $this->creer($import, $ligne, $pays));

            if ($organisation !== null) {
                $parTitulaire[(int) $ligne->owner_id][] = (int) $ligne->id;
            }
        });

        $this->signalerTitulairesMultiples($import, $parTitulaire);
    }

    /**
     * @param  array<array-key, mixed>  $pays
     */
    private function creer(LegacyImport $import, stdClass $ancienne, array $pays): ?string
    {
        $ancienId = (int) $ancienne->id;
        $type = match ($ancienne->kind) {
            'individual' => OrganizationKind::Individual,
            'company' => OrganizationKind::Agency,
            default => null,
        };

        if ($type === null) {
            return $import->reject('agencies', $ancienId, 'organization', 'type d\'agence inconnu');
        }

        $code = Str::upper(trim((string) ($pays[(int) $ancienne->country_id] ?? '')));

        if (CountryRegistry::find($code) === null) {
            return $import->reject('agencies', $ancienId, 'organization', 'pays absent ou non ouvert dans la nouvelle application');
        }

        $titulaire = $import->find('users', (int) $ancienne->owner_id, 'user');
        $createur = $titulaire ?? $import->find('users', (int) $ancienne->created_by, 'user');

        if ($createur === null) {
            return $import->reject('agencies', $ancienId, 'organization', 'ni le compte du titulaire ni celui du créateur n\'a été repris');
        }

        $nom = trim((string) $ancienne->name);

        if ($nom === '') {
            return $import->reject('agencies', $ancienId, 'organization', 'nom de l\'agence absent');
        }

        if ($titulaire === null) {
            $import->anomaly('agencies', $ancienId, 'compte du titulaire non repris : organisation rattachée au compte de son créateur');
        }

        if (mb_strlen($nom) > self::NOM_MAX) {
            $import->anomaly('agencies', $ancienId, 'nom de l\'agence tronqué à 160 caractères');
            $nom = mb_substr($nom, 0, self::NOM_MAX);
        } elseif (mb_strlen($nom) < 2) {
            $import->anomaly('agencies', $ancienId, 'nom de l\'agence d\'un seul caractère : à compléter');
        }

        if ($ancienne->created_at === null) {
            $import->anomaly('agencies', $ancienId, 'date de création absente : date de la reprise posée');
        }

        $creeLe = Carbon::parse($ancienne->created_at ?? now());
        $modifieLe = Carbon::parse($ancienne->updated_at ?? $creeLe);
        $suspendue = (int) $ancienne->is_suspended === 1;

        if ($suspendue) {
            $import->anomaly('agencies', $ancienId, 'agence suspendue sans motif dans l\'ancienne application : motif « security » posé, à confirmer');
        }

        $organisation = new Organization;
        $organisation->forceFill([
            'id' => (string) Str::uuid7($creeLe),
            'kind' => $type,
            'name' => $nom,
            'country' => $code,
            'timezone' => OrganizationTimezone::defaultFor($code),
            'two_factor_required' => false,
            'created_by_user_id' => $createur,
            'suspended_at' => $suspendue ? Carbon::parse($ancienne->suspended_at ?? $modifieLe) : null,
            'suspension_reason' => $suspendue ? SuspensionReason::Security : null,
            'created_at' => $creeLe,
            'updated_at' => $modifieLe,
        ])->saveQuietly();

        $this->audit->handle(
            'organizations.organization.imported',
            metadata: ['legacy_id' => $ancienId, 'suspended' => $suspendue],
            subject: $organisation,
        );

        return $organisation->id;
    }

    /**
     * @param  array<int, list<int>>  $parTitulaire
     */
    private function signalerTitulairesMultiples(LegacyImport $import, array $parTitulaire): void
    {
        $plafond = (int) config('organizations.creation.max_owned_per_user');

        foreach ($parTitulaire as $agences) {
            if (count($agences) < 2) {
                continue;
            }

            foreach ($agences as $agence) {
                $import->anomaly('agencies', $agence, 'titulaire de plusieurs organisations reprises : à vérifier');

                if (count($agences) >= $plafond) {
                    $import->anomaly('agencies', $agence, 'titulaire au plafond de création d\'organisations : il ne pourra plus en créer');
                }
            }
        }
    }
}
