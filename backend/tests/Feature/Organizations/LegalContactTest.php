<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\OrganizationLegalIdentity;
use App\Shared\Tenancy\CurrentOrganization;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->url = "/api/v1/org/{$this->org->id}/legal-identity";
    $this->corps = [
        'legal_name' => 'Cabinet Delmas', 'address' => ['line1' => '24 avenue de la République', 'postal_code' => '75011', 'city' => 'Paris', 'country' => 'FR'],
        'siren' => '912345678', 'vat_regime' => 'normal', 'vat_on_debits' => false,
    ];
});

it('enregistre le téléphone et l\'e-mail de contact, et les garde quand ils ne sont pas envoyés', function (): void {
    $this->actingAs($this->titulaire);

    $this->putJson($this->url, [...$this->corps, 'phone' => ' +33 1 00 00 00 21 ', 'contact_email' => 'contact@delmas.example'])
        ->assertSuccessful()->assertJsonPath('data.phone', '+33 1 00 00 00 21')->assertJsonPath('data.contact_email', 'contact@delmas.example');
    $this->putJson($this->url, $this->corps)->assertSuccessful()->assertJsonPath('data.phone', '+33 1 00 00 00 21');
    $this->getJson($this->url)->assertOk()->assertJsonPath('data.contact_email', 'contact@delmas.example');
    $this->putJson($this->url, [...$this->corps, 'phone' => '', 'contact_email' => null])
        ->assertSuccessful()->assertJsonPath('data.phone', null)->assertJsonPath('data.contact_email', null);
});

it('refuse un contact mal formé sans rien écrire', function (string $champ, string $valeur): void {
    $this->actingAs($this->titulaire)->putJson($this->url, [...$this->corps, $champ => $valeur])
        ->assertUnprocessable()->assertJsonPath("errors.{$champ}.0", fn (string $message): bool => $message !== '');

    expect(app(CurrentOrganization::class)->run($this->org->id, fn (): int => OrganizationLegalIdentity::query()->count()))->toBe(0);
})->with([['phone', 'appelez-moi'], ['contact_email', 'pas-une-adresse']]);

it('répond 401 sans session, 403 au gestionnaire et 404 à une autre organisation', function (): void {
    $this->putJson($this->url, $this->corps)->assertUnauthorized();

    $this->actingAs(D::membre($this->org, MemberRole::Manager))->putJson($this->url, $this->corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    D::changerDeCompte($this, D::titulaire(D::organisation()));
    $this->putJson($this->url, $this->corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});
