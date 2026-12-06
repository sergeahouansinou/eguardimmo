<?php

declare(strict_types=1);

use Tests\Feature\Maintenance\MaintenanceContext as C;
use Tests\Feature\Owner\OwnerReadContext as R;
use Tests\Feature\Owner\OwnerReportingContext as X;

beforeEach(function (): void {
    C::preparer($this);
    $this->scene = C::agence();
});

it('rend la nature d\'intervention au locataire dans la langue demandée', function (string $entete, string $attendu): void {
    C::signaler($this, $this->scene)->assertCreated();
    C::comme($this, $this->scene['tenant']);

    $this->getJson(C::BASE.'/tenant/interventions', ['Accept-Language' => $entete])
        ->assertOk()
        ->assertJsonPath('data.0.nature', ['key' => 'plumbing', 'label' => $attendu]);

    $natures = collect($this->getJson(C::BASE.'/tenant/interventions/options', ['Accept-Language' => $entete])->assertOk()->json('data.0.natures'));

    expect($natures->firstWhere('key', 'heating')['label'])->toBe($entete === 'en' ? 'Heating' : 'Chauffage');
})->with([
    'français' => ['fr', 'Plomberie'],
    'anglais' => ['en', 'Plumbing'],
    'langue inconnue' => ['de', 'Plomberie'],
]);

it('rend la nature d\'intervention au mandant dans la langue demandée', function (string $entete, string $attendu): void {
    $mandant = X::rattacher($this->scene['org'], $this->scene['mandant']);
    $id = C::enDevis($this, $this->scene, 60000);
    $devis = (string) C::devis($this, $this->scene, $id, 60000)->assertCreated()->json('data.id');
    $this->postJson(C::url($this->scene['org'], "/interventions/{$id}/quotes/{$devis}/submit"))->assertOk();

    $this->withHeader('Accept-Language', $entete);

    R::lire($this, $mandant, '/interventions')
        ->assertOk()
        ->assertHeader('Content-Language', $entete)
        ->assertJsonPath('data.0.nature', ['key' => 'plumbing', 'label' => $attendu]);
})->with([
    'français' => ['fr', 'Plomberie'],
    'anglais' => ['en', 'Plumbing'],
]);
