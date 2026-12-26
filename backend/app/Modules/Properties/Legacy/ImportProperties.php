<?php

declare(strict_types=1);

namespace App\Modules\Properties\Legacy;

use App\Modules\Catalog\Data\TermData;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Properties\Enums\PropertyType;
use App\Modules\Properties\Models\Property;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use stdClass;

final readonly class ImportProperties
{
    private const int NOM_MAX = 200;

    public function __construct(
        private ImportUnits $lots,
        private LegacyAddress $adresses,
        private TermDirectory $termes,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $libelles = $import->source('type_immovables')->pluck('libelle', 'id')->all();

        $import->source('announces')->orderBy('id')->each(function (object $ligne) use ($import, $libelles): void {
            /** @var stdClass $ligne */
            $this->reprendre($import, $ligne, (string) ($libelles[(int) $ligne->type_immovable_id] ?? ''));
        });

        $this->signalerPhotos($import);
    }

    private function reprendre(LegacyImport $import, stdClass $annonce, string $libelle): void
    {
        $ancienId = (int) $annonce->id;
        $organisation = $import->find('agencies', (int) $annonce->agency_id, 'organization');

        if ($organisation === null) {
            $import->reject('announces', $ancienId, 'property', 'organisation non reprise');

            return;
        }

        $genre = LegacyPropertyKind::fromLabel($libelle);

        if ($genre === null) {
            $import->reject('announces', $ancienId, 'property', 'type de bien inconnu');

            return;
        }

        $terme = $this->contexte->run($organisation, fn (): ?TermData => Arr::first(
            $this->termes->list(VocabularyKey::UnitType),
            fn (TermData $t): bool => $t->isPlatform && $t->key === $genre->unitTypeKey,
        ));

        if ($terme === null) {
            $import->reject('announces', $ancienId, 'property', 'type de lot absent du référentiel de la plateforme');

            return;
        }

        $bien = $import->once('announces', $ancienId, 'property', fn (): string => $this->contexte->run(
            $organisation,
            fn (): string => $this->creer($import, $annonce, $genre),
        ));

        if ($bien !== null) {
            $this->lots->handle($import, $annonce, $organisation, $bien, $terme);
        }
    }

    private function creer(LegacyImport $import, stdClass $annonce, LegacyPropertyKind $genre): string
    {
        $ancienId = (int) $annonce->id;
        $type = $genre->type;
        $vivants = $import->source('announce_units')->where('announce_id', $ancienId)->whereNull('deleted_at')->count();

        if ($genre->warning !== null) {
            $import->anomaly('announces', $ancienId, $genre->warning);
        }

        if ($type->singleUnit() && $vivants > 1) {
            $import->anomaly('announces', $ancienId, 'maison à plusieurs lots : reprise en immeuble');
            $type = PropertyType::Building;
        }

        $this->signalerNonRepris($import, $annonce, $vivants);

        $creeLe = Carbon::parse($annonce->created_at ?? now());
        $modifieLe = Carbon::parse($annonce->updated_at ?? $creeLe);

        $bien = new Property;
        $bien->forceFill([
            'id' => (string) Str::uuid7($creeLe),
            'organization_id' => $this->contexte->id(),
            'name' => $this->nom($import, $annonce),
            'type' => $type,
            'address' => $this->adresses->of($import, $annonce, $this->paysAgence($import, (int) $annonce->agency_id)),
            'custom_fields' => [],
            'lock_version' => 1,
            'archived_at' => $annonce->deleted_at === null ? null : Carbon::parse($annonce->deleted_at),
            'created_at' => $creeLe,
            'updated_at' => $modifieLe,
        ])->saveQuietly();

        $this->audit->handle(
            'properties.property.imported',
            metadata: ['legacy_id' => $ancienId, 'type' => $type->value, 'archived' => $bien->archived_at !== null],
            subject: $bien,
        );

        return $bien->id;
    }

    private function nom(LegacyImport $import, stdClass $annonce): string
    {
        $ancienId = (int) $annonce->id;
        $nom = Str::squish((string) $annonce->title);

        if ($nom === '') {
            $import->anomaly('announces', $ancienId, 'titre absent : bien nommé d\'après sa référence');
            $nom = Str::squish((string) $annonce->reference);
            $nom = $nom === '' ? "Bien {$ancienId}" : $nom;
        }

        if (mb_strlen($nom) > self::NOM_MAX) {
            $import->anomaly('announces', $ancienId, 'titre tronqué à 200 caractères');
        }

        return rtrim(mb_substr($nom, 0, self::NOM_MAX));
    }

    private function paysAgence(LegacyImport $import, int $agence): string
    {
        $pays = $import->source('countries')
            ->where('id', $import->source('agencies')->where('id', $agence)->value('country_id'))
            ->value('iso');

        return Str::upper(trim((string) $pays));
    }

    private function signalerNonRepris(LegacyImport $import, stdClass $annonce, int $vivants): void
    {
        $ecarts = [
            'référence de l\'annonce non conservée : les lots gardent la leur' => $vivants > 0 && trim((string) $annonce->reference) !== '',
            'propriétaire désigné non repris : à saisir comme détenteur du lot' => $annonce->owner_user_id !== null,
            'étage non repris : à saisir sur le lot' => (int) $annonce->stage_number > 0,
            'terrasse non reprise' => (int) $annonce->have_terrace === 1,
            'référence cadastrale non reprise' => trim((string) $annonce->cadastral_reference) !== '',
            'description non reprise : la fiche du bien n\'en porte pas' => trim((string) $annonce->description) !== '',
            'loyer, charges et dépôt annoncés non repris sur le bien' => max((float) $annonce->price, (float) $annonce->charges, (float) $annonce->security_deposit) > 0,
            'cuisines, salons et toilettes non repris : aucun champ sur le lot' => max((int) $annonce->cookroom_number, (int) $annonce->living_room_number, (int) $annonce->toilet_number) > 0,
            'date de création absente : date de la reprise posée' => $annonce->created_at === null,
        ];

        foreach (array_keys(array_filter($ecarts)) as $motif) {
            $import->anomaly('announces', (int) $annonce->id, $motif);
        }
    }

    private function signalerPhotos(LegacyImport $import): void
    {
        $import->source('announce_images')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            if ($import->find('announce_images', (int) $ligne->id, 'unit_photo') === null) {
                $import->anomaly('announce_images', (int) $ligne->id, 'photo pas encore reprise : lancer « files » puis « unit-photos »');
            }
        });
    }
}
