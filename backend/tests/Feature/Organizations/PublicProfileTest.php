<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\VatRegime;
use App\Modules\Organizations\Models\OrganizationLegalIdentity;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use App\Shared\Audit\AuditLog;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->url = "/api/v1/org/{$this->org->id}/public-profile";
    $this->identite = fn () => C::dans($this->org, fn () => OrganizationLegalIdentity::query()->create([
        'legal_name' => 'SAS Immobilière des Lilas',
        'address' => ['line1' => '12 rue des Lilas', 'postal_code' => '94450', 'city' => 'Limeil-Brévannes', 'country' => 'FR'],
        'siren' => '552100554',
        'currency' => 'EUR',
        'vat_regime' => VatRegime::Normal,
        'vat_on_debits' => false,
    ]));
    $this->corps = ['listed' => true, 'show_phone' => true, 'show_email' => false];
});

it('protège la fiche publique : 401 sans session, 404 hors organisation, 403 en écriture sans rôle d\'administration', function (): void {
    $this->getJson($this->url)->assertUnauthorized();
    $this->putJson($this->url, $this->corps)->assertUnauthorized();

    $this->actingAs(C::titulaire(C::organisation()));
    $this->getJson($this->url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->putJson($this->url, $this->corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    foreach ([MemberRole::Manager, MemberRole::Accountant] as $role) {
        C::changerDeCompte($this, C::membre($this->org, $role));
        $this->getJson($this->url)->assertOk();
        $this->putJson($this->url, $this->corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    expect(C::dans($this->org, fn () => OrganizationPublicProfile::query()->count()))->toBe(0);
});

it('rend une fiche vide tant qu\'aucune n\'existe', function (): void {
    $this->actingAs($this->titulaire);

    $this->getJson($this->url)->assertOk()->assertExactJson(['data' => ['ref' => null, 'listed' => false, 'show_phone' => false, 'show_email' => false, 'verified' => false]]);
});

it('crée la fiche avec une référence opaque, la garde au second appel et la rend visible dans la liste publique', function (): void {
    ($this->identite)();
    M::annonce($this->org);
    $this->actingAs($this->titulaire);

    $premiere = $this->putJson($this->url, $this->corps)->assertCreated();
    $ref = $premiere->json('data.ref');

    expect($ref)->toMatch('/^[a-z2-9]{12}$/')->and($premiere->json('data'))->toBe(['ref' => $ref, 'listed' => true, 'show_phone' => true, 'show_email' => false, 'verified' => false]);

    $this->putJson($this->url, ['listed' => true, 'show_phone' => false, 'show_email' => true])->assertOk()->assertJsonPath('data.ref', $ref)->assertJsonPath('data.show_email', true);
    $this->getJson($this->url)->assertOk()->assertJsonPath('data.ref', $ref);

    expect(C::dans($this->org, fn () => OrganizationPublicProfile::query()->count()))->toBe(1);
    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertJsonPath('data.0.ref', $ref);

    $this->putJson($this->url, ['listed' => false, 'show_phone' => false, 'show_email' => false])->assertOk();
    $this->getJson('/api/v1/marketplace/agencies')->assertOk()->assertJsonPath('data', []);
    $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertNotFound();
});

it('refuse de publier la fiche sans identité légale, mais accepte de la désactiver', function (): void {
    $this->actingAs($this->titulaire);

    $this->putJson($this->url, $this->corps)->assertUnprocessable()->assertJsonPath('code', 'public_profile_incomplete');
    $this->putJson($this->url, ['listed' => false, 'show_phone' => false, 'show_email' => false])->assertCreated();
    expect(C::dans($this->org, fn () => OrganizationPublicProfile::query()->count()))->toBe(1);
});

it('réserve la fiche publique aux agences', function (): void {
    $this->org->forceFill(['kind' => OrganizationKind::Individual])->save();
    ($this->identite)();
    $this->actingAs($this->titulaire);

    $this->putJson($this->url, $this->corps)->assertUnprocessable()->assertJsonPath('code', 'public_profile_unavailable');
    expect(C::dans($this->org, fn () => OrganizationPublicProfile::query()->count()))->toBe(0);
});

it('refuse un corps hors liste blanche et ignore référence, vérification et organisation envoyées', function (): void {
    ($this->identite)();
    $this->actingAs($this->titulaire);

    foreach ([[], ['listed' => 'oui', 'show_phone' => true, 'show_email' => true], ['listed' => true, 'show_phone' => [true], 'show_email' => true], ['listed' => true, 'show_phone' => true]] as $corps) {
        $this->putJson($this->url, $corps)->assertUnprocessable();
    }

    $reponse = $this->putJson($this->url, [...$this->corps, 'public_ref' => 'aaaaaaaaaaaa', 'verified' => true, 'verified_at' => '2020-01-01', 'organization_id' => C::organisation()->id])->assertCreated();
    $profil = C::dans($this->org, fn () => OrganizationPublicProfile::query()->firstOrFail());

    expect($reponse->json('data.ref'))->not->toBe('aaaaaaaaaaaa')->and($reponse->json('data.verified'))->toBeFalse()
        ->and($profil->organization_id)->toBe($this->org->id)->and($profil->verified_at)->toBeNull();
});

it('journalise la création de la fiche', function (): void {
    ($this->identite)();
    $this->actingAs($this->titulaire);
    $this->putJson($this->url, $this->corps)->assertCreated();

    expect(AuditLog::query()->where('action', 'like', 'organization_public_profile.%')->count())->toBeGreaterThanOrEqual(1);
});

it('affiche « vérifiée » seulement quand la plateforme a posé la vérification', function (): void {
    ($this->identite)();
    M::annonce($this->org);
    $this->actingAs($this->titulaire);
    $ref = $this->putJson($this->url, $this->corps)->assertCreated()->json('data.ref');
    $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertOk()->assertJsonPath('data.verified', false);

    C::dans($this->org, fn () => OrganizationPublicProfile::query()->firstOrFail()->forceFill(['verified_at' => now()])->save());

    $this->getJson("/api/v1/marketplace/agencies/{$ref}")->assertOk()->assertJsonPath('data.verified', true);
    $this->getJson($this->url)->assertJsonPath('data.verified', true);
});
