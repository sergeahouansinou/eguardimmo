<?php

declare(strict_types=1);

use Tests\Feature\Parties\PartiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->actingAs(C::titulaire($this->org));
});

it('enregistre et modifie la profession d\'une personne', function (): void {
    $id = $this->postJson(C::url($this->org), ['kind' => 'person', 'last_name' => 'Chevalier', 'profession' => ' Architecte '])
        ->assertCreated()->assertJsonPath('data.profession', 'Architecte')->json('data.id');

    $this->patchJson(C::url($this->org, "/{$id}"), ['lock_version' => 1, 'profession' => 'Retraité'])->assertOk()->assertJsonPath('data.profession', 'Retraité');
    $this->patchJson(C::url($this->org, "/{$id}"), ['lock_version' => 2, 'profession' => ''])->assertOk()->assertJsonPath('data.profession', null);
});

it('refuse une profession sur une société ou contenant du balisage', function (): void {
    $this->postJson(C::url($this->org), ['kind' => 'company', 'company_name' => 'SCI Chevalier', 'profession' => 'Gérant'])
        ->assertUnprocessable()->assertJsonValidationErrors('profession');
    $this->postJson(C::url($this->org), ['kind' => 'person', 'last_name' => 'Roux', 'profession' => '<b>x</b>'])
        ->assertUnprocessable()->assertJsonValidationErrors('profession');
});
