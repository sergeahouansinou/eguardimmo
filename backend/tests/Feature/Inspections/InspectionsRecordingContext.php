<?php

declare(strict_types=1);

namespace Tests\Feature\Inspections;

use App\Modules\Identity\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Tenant\TenantWriteContext as W;

final class InspectionsRecordingContext
{
    /**
     * Pose `w`, `org`, `lease` et `manager` sur le test : agence, bail signé, équipe, temps figé.
     */
    public static function monde(mixed $test): void
    {
        $test->w = W::monde($test);
        $test->org = $test->w['org'];
        $test->lease = $test->w['moi']['lease'];
        $test->manager = $test->w['manager'];
    }

    public static function url(mixed $test, string $chemin): string
    {
        return "/api/v1/org/{$test->org->id}{$chemin}";
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public static function envoyer(mixed $test, string $methode, string $chemin, array $corps = [], ?User $compte = null, ?object $organisation = null): TestResponse
    {
        $cible = $organisation === null ? self::url($test, $chemin) : "/api/v1/org/{$organisation->id}{$chemin}";
        $connecte = R::changerDeCompte($test, $compte ?? $test->manager);

        return match ($methode) {
            'get' => $connecte->getJson($cible),
            'post' => $connecte->post($cible, $corps, ['Accept' => 'application/json']),
            'patch' => $connecte->patchJson($cible, $corps),
            'delete' => $connecte->deleteJson($cible),
        };
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public static function brouillon(mixed $test, array $corps = [], ?User $compte = null): TestResponse
    {
        return self::envoyer($test, 'post', "/leases/{$test->lease->id}/inspections", [
            'kind' => 'entry', 'performed_on' => '2026-11-10', 'performed_by' => 'agent', 'client_id' => (string) Str::uuid7(), ...$corps,
        ], $compte);
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public static function element(mixed $test, string $id, array $corps = [], ?User $compte = null, ?object $organisation = null): TestResponse
    {
        return self::envoyer($test, 'post', "/inspections/{$id}/elements", [
            'zone' => 'Salon', 'type' => 'Murs', 'condition' => 'ok', 'client_id' => (string) Str::uuid7(), ...$corps,
        ], $compte, $organisation);
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public static function cloturer(mixed $test, string $id, array $corps = [], ?User $compte = null, ?object $organisation = null): TestResponse
    {
        return self::envoyer($test, 'post', "/inspections/{$id}/close", [
            'lock_version' => 1,
            'file' => W::pdf('etat-des-lieux.pdf'),
            'signatories' => [
                ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'signed'],
                ['name' => 'Locataire Test', 'capacity' => 'Locataire', 'date' => '2026-11-10', 'outcome' => 'refused', 'refusal_reason' => 'Désaccord sur l\'état du parquet'],
            ],
            'client' => ['first_name' => 'Awa', 'last_name' => 'Diallo', 'email' => 'awa@example.test'],
            ...$corps,
        ], $compte, $organisation);
    }

    /**
     * Brouillon portant un élément, prêt à clôturer.
     */
    public static function pret(mixed $test): string
    {
        $id = (string) self::brouillon($test)->assertCreated()->json('data.id');
        self::element($test, $id)->assertCreated();

        return $id;
    }

    public static function photo(string $nom = 'mur.jpg'): UploadedFile
    {
        return UploadedFile::fake()->image($nom, 60, 40);
    }
}
