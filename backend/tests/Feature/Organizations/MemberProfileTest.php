<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\SuspensionReason;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->comptable = D::membre($this->org, MemberRole::Accountant);
    $this->url = "/api/v1/org/{$this->org->id}/profile";
    $this->corps = ['first_name' => 'Sophie', 'last_name' => 'Delmas', 'civility' => 'mrs', 'job_title' => 'Gérante'];
});

/**
 * @return array<string, mixed>
 */
function fiche(mixed $test, string $compte): array
{
    return app(CurrentOrganization::class)->run($test->org->id, fn (): array => OrganizationMember::query()->where('user_id', $compte)->sole()->toArray());
}

it('laisse chaque membre tenir sa propre fiche, sans toucher ni rôle ni adresse', function (): void {
    $this->actingAs($this->comptable);

    $this->patchJson($this->url, [...$this->corps, 'role' => 'owner', 'email' => 'autre@exemple.fr', 'status' => 'disabled'])
        ->assertOk()
        ->assertJsonPath('data.first_name', 'Sophie')
        ->assertJsonPath('data.civility', 'mrs')
        ->assertJsonPath('data.job_title', 'Gérante')
        ->assertJsonPath('data.self', true)
        ->assertJsonPath('data.role', 'accountant')
        ->assertJsonPath('data.status', 'active')
        ->assertJsonPath('data.email', $this->comptable->email);

    expect(fiche($this, $this->titulaire->id)['first_name'])->not->toBe('Sophie');
});

it('accepte de vider la civilité et la fonction', function (): void {
    $this->actingAs($this->titulaire);
    $this->patchJson($this->url, $this->corps)->assertOk();

    $this->patchJson($this->url, [...$this->corps, 'civility' => null, 'job_title' => ''])
        ->assertOk()->assertJsonPath('data.civility', null)->assertJsonPath('data.job_title', null);
});

it('ne montre civilité et fonction qu\'à leur titulaire', function (): void {
    $this->actingAs($this->comptable)->patchJson($this->url, $this->corps)->assertOk();
    D::changerDeCompte($this, $this->titulaire);

    $vu = collect($this->getJson("/api/v1/org/{$this->org->id}/members")->assertOk()->json('data'))->firstWhere('email', $this->comptable->email);

    expect($vu['civility'])->toBeNull()->and($vu['job_title'])->toBeNull();
});

it('masque la civilité au journal d\'activité', function (): void {
    $this->actingAs($this->titulaire)->patchJson($this->url, $this->corps)->assertOk();

    expect(json_encode(AuditLog::query()->pluck('changes')->all(), JSON_THROW_ON_ERROR))->not->toContain('"mrs"');
});

it('refuse une fiche hors liste blanche', function (array $corps, string $champ): void {
    $this->actingAs($this->titulaire)->patchJson($this->url, [...$this->corps, ...$corps])
        ->assertUnprocessable()->assertJsonPath("errors.{$champ}.0", fn (string $message): bool => $message !== '');
})->with([
    'prénom vide' => [['first_name' => ''], 'first_name'],
    'balise' => [['last_name' => '<b>x</b>'], 'last_name'],
    'civilité inconnue' => [['civility' => 'dr'], 'civility'],
    'fonction trop longue' => [['job_title' => str_repeat('a', 121)], 'job_title'],
]);

it('répond 401 sans session, 404 hors organisation et 403 pour une organisation suspendue', function (): void {
    $this->patchJson($this->url, $this->corps)->assertUnauthorized();

    $autre = D::organisation();
    $this->actingAs(D::titulaire($autre))->patchJson($this->url, $this->corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    $this->org->forceFill(['suspended_at' => now(), 'suspension_reason' => SuspensionReason::cases()[0]])->save();
    D::changerDeCompte($this, $this->titulaire);
    $this->patchJson($this->url, $this->corps)->assertForbidden()->assertJsonPath('code', 'organization_suspended');

    expect(fiche($this, $this->titulaire->id)['first_name'])->not->toBe('Sophie');
});
