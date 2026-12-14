<?php

declare(strict_types=1);

use Tests\Feature\Maintenance\MaintenanceContext as M;

beforeEach(function (): void {
    M::preparer($this);
    $this->scene = M::agence(plafond: 20000);
    $this->intervention = M::enDevis($this, $this->scene);
    $this->devis = (string) M::devis($this, $this->scene, $this->intervention, 30000)->assertCreated()->json('data.id');
    $this->url = M::url($this->scene['org'], "/quotes/{$this->devis}/submission");
});

it('rend le devis à soumettre avec le plafond dépassé, le destinataire et le prochain reversement', function (): void {
    M::comme($this, $this->scene['owner']);

    $reponse = $this->getJson($this->url)->assertOk()
        ->assertJsonPath('data.quote.total_net.amount', 30000)
        ->assertJsonPath('data.quote.total_gross.amount', 36000)
        ->assertJsonPath('data.supplier.id', $this->scene['supplier']->id)
        ->assertJsonPath('data.intervention.id', $this->intervention)
        ->assertJsonPath('data.intervention.responsibility', 'owner')
        ->assertJsonPath('data.ceiling.amount.amount', 20000)
        ->assertJsonPath('data.ceiling.exceeded_by.amount', 16000)
        ->assertJsonPath('data.ceiling.requires_approval', true)
        ->assertJsonPath('data.approval', null)
        ->assertJsonPath('data.response_deadline_hours', 48);

    expect($reponse->json('data.mandate.reference'))->not->toBeNull()
        ->and($reponse->json('data.mandant.name'))->not->toBeNull()
        ->and($reponse->json('data.quote.lines'))->not->toBeEmpty()
        ->and(array_sum(array_column(array_column($reponse->json('data.quote.lines'), 'gross_amount'), 'amount')))->toBe(36000)
        ->and($reponse->json('data.quote.file_id'))->not->toBeNull()
        ->and($reponse->json('data.next_payout_on'))->toBeGreaterThanOrEqual(now()->toDateString());

    $this->postJson(M::url($this->scene['org'], "/interventions/{$this->intervention}/quotes/{$this->devis}/submit"))->assertOk();

    $this->getJson($this->url)->assertOk()->assertJsonPath('data.quote.status', 'submitted')->assertJsonPath('data.approval.status', 'pending');
});

it('refuse l’anonyme', function (): void {
    auth()->forgetGuards();
    $this->getJson($this->url)->assertUnauthorized();
});

it('refuse une autre organisation et un devis inconnu', function (): void {
    $autre = M::agence();
    M::comme($this, $autre['owner']);

    $this->getJson($this->url)->assertNotFound();
    $this->getJson(M::url($autre['org'], "/quotes/{$this->devis}/submission"))->assertNotFound()->assertJsonPath('code', 'intervention_quote_not_found');
});
