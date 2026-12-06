<?php

declare(strict_types=1);

namespace App\Modules\Parties\Legacy;

use App\Modules\Parties\Enums\ContactPointType;
use App\Modules\Parties\Models\ContactPoint;
use App\Modules\Parties\Models\Party;
use App\Modules\Parties\Support\ContactPointValue;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use stdClass;

final readonly class ImportContactPoints
{
    /**
     * Coordonnées principales d'une fiche reprise ; à appeler dans la transaction et le contexte d'organisation de la fiche.
     */
    public function handle(LegacyImport $import, Party $partie, int $ancienneFiche, int $ancienUtilisateur, stdClass $personne): void
    {
        $adresse = trim((string) $personne->email);

        // L'ancienne application suffixait l'adresse d'un compte supprimé, qui reste syntaxiquement valide.
        if (str_ends_with($adresse, "-{$ancienUtilisateur}-deleted")) {
            $import->anomaly('tenants', $ancienneFiche, 'adresse e-mail d\'un compte supprimé : non reprise');
        } else {
            $this->creer($import, $partie, $ancienneFiche, ContactPointType::Email, $adresse, 'adresse e-mail invalide : non reprise');
        }

        $this->creer($import, $partie, $ancienneFiche, ContactPointType::Phone, trim((string) $personne->telephone), 'numéro de téléphone invalide : non repris');
    }

    private function creer(LegacyImport $import, Party $partie, int $ancienneFiche, ContactPointType $type, string $saisie, string $motif): void
    {
        if ($saisie === '') {
            return;
        }

        try {
            $valeur = ContactPointValue::normalize($type, $saisie);
        } catch (ValidationException) {
            $import->anomaly('tenants', $ancienneFiche, $motif);

            return;
        }

        $point = new ContactPoint;
        $point->forceFill([
            'id' => (string) Str::uuid7($partie->getAttribute('created_at')),
            'organization_id' => $partie->organization_id,
            'party_id' => $partie->id,
            'type' => $type,
            'value' => $valeur,
            'is_primary' => true,
            'primary_slot' => 1,
            'created_at' => $partie->getAttribute('created_at'),
            'updated_at' => $partie->getAttribute('updated_at'),
        ])->saveQuietly();
    }
}
