<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->lot = C::lot($this->org, C::site($this->org));
    $this->incident = I::creer($this->org, ['unit_id' => $this->lot->id]);
    $this->actingAs($this->titulaire);
});

function routesDesIncidents(): array
{
    $id = test()->incident->id;
    $lecture = [
        ['get', I::url(test()->org), []],
        ['get', I::url(test()->org, '/elements'), []],
        ['get', I::url(test()->org, "/{$id}"), []],
    ];
    $ecriture = [
        ['post', I::url(test()->org), I::incident(test()->lot->id)],
        ['patch', I::url(test()->org, "/{$id}/status"), ['status' => 'resolved', 'lock_version' => 1]],
        ['delete', I::url(test()->org, "/{$id}"), []],
        ['post', I::url(test()->org, "/{$id}/tasks"), ['title' => 'Réparer', 'due_on' => '2026-12-01']],
    ];

    return [$lecture, $ecriture];
}

it('refuse sans jeton chaque route du module', function (): void {
    [$lecture, $ecriture] = routesDesIncidents();

    auth()->forgetGuards();
    foreach ([...$lecture, ...$ecriture] as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }
});

it('laisse le comptable lire et lui refuse toute écriture', function (): void {
    [$lecture, $ecriture] = routesDesIncidents();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($lecture as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertOk();
    }
    foreach ($ecriture as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    expect(I::enBase($this->org, $this->incident->id)->trashed())->toBeFalse();
});

it('autorise les écritures à owner, admin et manager', function (MemberRole $role): void {
    C::changerDeCompte($this, C::membre($this->org, $role));

    $this->postJson(I::url($this->org), I::incident($this->lot->id))->assertCreated();
})->with([MemberRole::Admin, MemberRole::Manager]);

it('ne montre pas l\'organisation d\'un autre compte', function (): void {
    [$lecture, $ecriture] = routesDesIncidents();

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ([...$lecture, ...$ecriture] as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
});

it('répond 404 incident_not_found pour un incident d\'une autre organisation, supprimé ou inconnu', function (): void {
    $autre = C::organisation();
    $etranger = I::creer($autre, ['unit_id' => C::lot($autre, C::site($autre))->id]);
    $supprime = I::creer($this->org, ['unit_id' => $this->lot->id]);
    $this->deleteJson(I::url($this->org, "/{$supprime->id}"))->assertNoContent();

    foreach ([$etranger->id, $supprime->id, (string) Str::uuid7()] as $id) {
        $this->getJson(I::url($this->org, "/{$id}"))->assertNotFound()->assertJsonPath('code', 'incident_not_found');
        $this->patchJson(I::url($this->org, "/{$id}/status"), ['status' => 'resolved', 'lock_version' => 1])->assertNotFound()->assertJsonPath('code', 'incident_not_found');
        $this->deleteJson(I::url($this->org, "/{$id}"))->assertNotFound()->assertJsonPath('code', 'incident_not_found');
        $this->postJson(I::url($this->org, "/{$id}/tasks"), ['title' => 'Réparer', 'due_on' => '2026-12-01'])->assertNotFound()->assertJsonPath('code', 'incident_not_found');
    }

    expect(I::enBase($autre, $etranger->id)->trashed())->toBeFalse();
    $this->getJson(I::url($this->org, '/pas-un-uuid'))->assertNotFound();
});
