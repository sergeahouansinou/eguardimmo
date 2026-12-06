<?php

declare(strict_types=1);

namespace App\Modules\Parties\Legacy;

use App\Modules\Parties\Enums\PartyKind;
use App\Modules\Parties\Models\Party;
use App\Modules\Parties\Support\PartyShape;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use stdClass;

final readonly class ImportParties
{
    private const array LANGUES = ['fr', 'en', 'nl', 'de'];

    public function __construct(
        private ImportContactPoints $coordonnees,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $import->source('tenants')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            $import->once('tenants', (int) $ligne->id, 'party', fn (): ?string => $this->creer($import, $ligne));
        });

        $this->signalerGarants($import);
    }

    private function creer(LegacyImport $import, stdClass $ancien): ?string
    {
        $ancienId = (int) $ancien->id;
        $organisation = $import->find('agencies', (int) $ancien->agency_id, 'organization');

        if ($organisation === null) {
            return $import->reject('tenants', $ancienId, 'party', 'organisation non reprise');
        }

        /** @var stdClass|null $personne */
        $personne = $import->source('users')->where('id', $ancien->user_id)->first(['firstname', 'lastname', 'email', 'telephone', 'lang', 'address']);

        if ($personne === null) {
            return $import->reject('tenants', $ancienId, 'party', 'utilisateur absent de l\'ancienne base');
        }

        $type = (int) $ancien->tenant_is_company === 1 ? PartyKind::Company : PartyKind::Person;
        $identite = $this->identite($import, $ancienId, $type, $personne);

        if ($identite === null) {
            return $import->reject('tenants', $ancienId, 'party', 'ni nom ni prénom');
        }

        $langue = Str::lower(trim((string) $personne->lang));

        if (! in_array($langue, self::LANGUES, true)) {
            $import->anomaly('tenants', $ancienId, 'langue absente ou non prise en charge : français retenu');
            $langue = 'fr';
        }

        $this->signalerNonRepris($import, $ancien, $personne);

        $creeLe = Carbon::parse($ancien->created_at ?? now());
        $modifieLe = Carbon::parse($ancien->updated_at ?? $creeLe);

        return $this->contexte->run($organisation, function () use ($import, $ancien, $ancienId, $personne, $type, $identite, $langue, $creeLe, $modifieLe): string {
            $partie = new Party;
            $partie->forceFill([
                'id' => (string) Str::uuid7($creeLe),
                'organization_id' => $this->contexte->id(),
                'kind' => $type,
                'display_name' => mb_substr(PartyShape::displayName($type, $identite), 0, 255),
                ...$identite,
                'language' => $langue,
                'custom_fields' => [],
                'lock_version' => 1,
                'archived_at' => $ancien->deleted_at === null ? null : Carbon::parse($ancien->deleted_at),
                'created_at' => $creeLe,
                'updated_at' => $modifieLe,
            ])->saveQuietly();

            $this->coordonnees->handle($import, $partie, $ancienId, (int) $ancien->user_id, $personne);

            $this->audit->handle(
                'parties.party.imported',
                metadata: ['legacy_id' => $ancienId, 'kind' => $type->value, 'archived' => $partie->archived_at !== null],
                subject: $partie,
            );

            return $partie->id;
        });
    }

    /**
     * @return array<string, string|null>|null
     */
    private function identite(LegacyImport $import, int $ancienId, PartyKind $type, stdClass $personne): ?array
    {
        $prenom = Str::squish((string) $personne->firstname);
        $nom = Str::squish((string) $personne->lastname);
        $complet = trim("{$prenom} {$nom}");

        if ($complet === '') {
            return null;
        }

        if ($type === PartyKind::Company) {
            $import->anomaly('tenants', $ancienId, 'locataire société : raison sociale composée du prénom et du nom, à vérifier');
            $identite = ['company_name' => $this->borner($import, $ancienId, $complet, 200)];
        } else {
            if ($nom === '') {
                $import->anomaly('tenants', $ancienId, 'nom de famille absent : le prénom en tient lieu');
                [$nom, $prenom] = [$prenom, ''];
            }

            $identite = [
                'last_name' => $this->borner($import, $ancienId, $nom, 120),
                'first_name' => $prenom === '' ? null : $this->borner($import, $ancienId, $prenom, 120),
            ];
        }

        PartyShape::assert($type, $identite);

        return $identite;
    }

    private function borner(LegacyImport $import, int $ancienId, string $valeur, int $maximum): string
    {
        if (mb_strlen($valeur) <= $maximum) {
            return $valeur;
        }

        $import->anomaly('tenants', $ancienId, 'nom tronqué à la longueur permise');

        return rtrim(mb_substr($valeur, 0, $maximum));
    }

    private function signalerNonRepris(LegacyImport $import, stdClass $ancien, stdClass $personne): void
    {
        $ancienId = (int) $ancien->id;

        $ecarts = [
            'adresse de l\'utilisateur non reprise : saisie libre sans ville ni pays' => trim((string) $personne->address) !== '',
            'identifiant fiscal non repris : à ressaisir sur la fiche' => trim((string) $ancien->ifu) !== '',
            'locataire inactif : fiche reprise sans cet état' => (int) $ancien->is_active === 0 && $ancien->deleted_at === null,
            'plusieurs fiches pour le même utilisateur dans l\'agence : à rapprocher' => $import->source('tenants')
                ->where('agency_id', $ancien->agency_id)->where('user_id', $ancien->user_id)->where('id', '!=', $ancienId)->exists(),
            'date de création absente : date de la reprise posée' => $ancien->created_at === null,
        ];

        foreach (array_keys(array_filter($ecarts)) as $motif) {
            $import->anomaly('tenants', $ancienId, $motif);
        }
    }

    private function signalerGarants(LegacyImport $import): void
    {
        $import->source('user_announce')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            if (trim("{$ligne->garant_firstname}{$ligne->garant_lastname}{$ligne->garant_address}") !== '') {
                $import->anomaly('user_announce', (int) $ligne->id, 'garant saisi sur la location : non repris, à créer à la main');
            }
        });
    }
}
