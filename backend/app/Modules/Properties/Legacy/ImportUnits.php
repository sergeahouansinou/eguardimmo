<?php

declare(strict_types=1);

namespace App\Modules\Properties\Legacy;

use App\Modules\Catalog\Data\TermData;
use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Properties\Models\Unit;
use App\Modules\Properties\Support\UnitCharacteristics;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use stdClass;

final readonly class ImportUnits
{
    private const int REFERENCE_MAX = 60;

    private const int SURFACE_MAX = 100_000_000;

    private const array PIECES = ['rooms' => 'room_number', 'bedrooms' => 'bedroom_number', 'bathrooms' => 'bathroom_number'];

    public function __construct(
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * La correspondance (announces → unit) désigne le lot d'un bail sans lot : le lot unique du bien, ou celui créé par défaut.
     */
    public function handle(LegacyImport $import, stdClass $annonce, string $organisation, string $bien, TermData $terme): void
    {
        $anciens = $import->source('announce_units')->where('announce_id', $annonce->id)->orderBy('id')->get();
        $vivants = $anciens->whereNull('deleted_at')->values();

        foreach ($anciens as $ancien) {
            /** @var stdClass $ancien */
            $unique = $vivants->count() === 1 && $ancien->deleted_at === null;

            $import->once('announce_units', (int) $ancien->id, 'unit', fn (): string => $this->contexte->run(
                $organisation,
                fn (): string => $this->creer($import, 'announce_units', $ancien, $annonce, $unique ? $annonce : null, $bien, $terme),
            ));
        }

        $annonceId = (int) $annonce->id;

        if ($vivants->isEmpty()) {
            $import->once('announces', $annonceId, 'unit', fn (): string => $this->contexte->run(
                $organisation,
                fn (): string => $this->creer($import, 'announces', $annonce, $annonce, $annonce, $bien, $terme),
            ));
        } elseif ($vivants->count() === 1) {
            $seul = (int) $vivants->sole()->id;

            $import->once('announces', $annonceId, 'unit', fn (): ?string => $import->find('announce_units', $seul, 'unit')
                ?? $import->reject('announces', $annonceId, 'unit', 'lot unique non repris'));
        }
    }

    /**
     * @param  stdClass|null  $repli  valeurs de l'annonce, utilisées quand le lot unique ne les porte pas
     */
    private function creer(LegacyImport $import, string $table, stdClass $ancien, stdClass $annonce, ?stdClass $repli, string $bien, TermData $terme): string
    {
        $ancienId = (int) $ancien->id;
        $valeur = function (string $colonne) use ($ancien, $repli): float {
            $propre = (float) ($ancien->{$colonne} ?? 0);

            return $propre > 0 || $repli === null ? $propre : (float) ($repli->{$colonne} ?? 0);
        };

        if (($ancien->unit_kind ?? null) === 'room') {
            $import->anomaly($table, $ancienId, 'chambre de colocation : type du bien retenu et nom non repris, faute de type chambre');
        }

        $creeLe = Carbon::parse($ancien->created_at ?? $annonce->created_at ?? now());
        $modifieLe = Carbon::parse($ancien->updated_at ?? $creeLe);
        $archiveLe = $ancien->deleted_at ?? $annonce->deleted_at;

        $lot = new Unit;
        $lot->forceFill([
            'id' => (string) Str::uuid7($creeLe),
            'organization_id' => $this->contexte->id(),
            'property_id' => $bien,
            'unit_type_term_id' => $terme->id,
            'reference' => $this->reference($import, $table, $ancienId, (string) $ancien->reference, $bien),
            'surface_hundredths' => $this->surface($import, $table, $ancienId, $valeur('superficie')),
            'characteristics' => $this->caracteristiques($import, $table, $ancienId, $terme, $valeur, $annonce->building_date),
            'custom_fields' => [],
            'lock_version' => 1,
            'archived_at' => $archiveLe === null ? null : Carbon::parse($archiveLe),
            'created_at' => $creeLe,
            'updated_at' => $modifieLe,
        ])->saveQuietly();

        $this->audit->handle(
            'properties.unit.imported',
            metadata: ['legacy_table' => $table, 'legacy_id' => $ancienId, 'default' => $table === 'announces'],
            subject: $lot,
        );

        return $lot->id;
    }

    private function reference(LegacyImport $import, string $table, int $ancienId, string $ancienne, string $bien): string
    {
        $reference = Str::squish($ancienne);

        if ($reference === '') {
            $import->anomaly($table, $ancienId, 'référence absente : référence de reprise attribuée');
            $reference = "LOT-{$ancienId}";
        }

        if (mb_strlen($reference) > self::REFERENCE_MAX) {
            $import->anomaly($table, $ancienId, 'référence tronquée à 60 caractères');
            $reference = rtrim(mb_substr($reference, 0, self::REFERENCE_MAX));
        }

        // L'unicité de MySQL ignore la casse et les accents, pas celle de SQLite.
        $forme = fn (string $r): string => Str::lower(Str::ascii($r));
        $prises = Unit::query()->where('property_id', $bien)->pluck('reference')->map(fn (mixed $r): string => $forme((string) $r))->flip();

        if (! $prises->has($forme($reference))) {
            return $reference;
        }

        $import->anomaly($table, $ancienId, 'référence déjà portée par un autre lot du bien : suffixe ajouté');

        for ($rang = 1; ; $rang++) {
            $suffixe = $rang === 1 ? "-{$ancienId}" : "-{$ancienId}-{$rang}";
            $candidate = mb_substr($reference, 0, self::REFERENCE_MAX - mb_strlen($suffixe)).$suffixe;

            if (! $prises->has($forme($candidate))) {
                return $candidate;
            }
        }
    }

    private function surface(LegacyImport $import, string $table, int $ancienId, float $metres): ?int
    {
        $centiemes = (int) round($metres * 100);

        if ($centiemes > self::SURFACE_MAX) {
            $import->anomaly($table, $ancienId, 'surface hors limites : non reprise');

            return null;
        }

        return $centiemes > 0 ? $centiemes : null;
    }

    /**
     * @param  callable(string): float  $valeur
     * @return array<string, mixed>
     */
    private function caracteristiques(LegacyImport $import, string $table, int $ancienId, TermData $terme, callable $valeur, mixed $construitLe): array
    {
        $sens = $terme->semanticKey === null ? null : UnitTypeSemantic::tryFrom($terme->semanticKey);
        $schema = UnitCharacteristics::schema($sens);
        $saisies = array_map(fn (string $colonne): int => (int) $valeur($colonne), self::PIECES);
        $saisies['construction_year'] = $construitLe === null ? 0 : Carbon::parse((string) $construitLe)->year;
        $retenues = [];

        foreach (array_filter($saisies, fn (int $n): bool => $n > 0) as $cle => $nombre) {
            $regle = $schema[$cle] ?? null;

            if ($regle === null) {
                $import->anomaly($table, $ancienId, 'pièces ou année non reprises : sans objet pour ce type de lot');
            } elseif ($nombre < ($regle['min'] ?? 0) || $nombre > ($regle['max'] ?? PHP_INT_MAX)) {
                $import->anomaly($table, $ancienId, 'nombre de pièces ou année hors limites : non repris');
            } else {
                $retenues[$cle] = $nombre;
            }
        }

        return UnitCharacteristics::validate($sens, $retenues);
    }
}
