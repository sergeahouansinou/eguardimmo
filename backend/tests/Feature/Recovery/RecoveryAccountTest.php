<?php

declare(strict_types=1);

use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Tenancy\CurrentOrganization;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Recovery\RecoveryContext as X;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    X::preparer($this);
});

function compte(array $s, string $suite = ''): string
{
    return X::url($s['org'], "/debtors/{$s['locataire']->id}/account{$suite}");
}

it('rend le compte du locataire : solde, paiements, composition, garanties et chronologie', function (): void {
    $s = X::impayes($this);
    $garant = L::partie($s['org']);
    R::lier($s['org'], $s['bail'], $garant, ['role' => LeasePartyRole::Guarantor, 'valid_from' => '2026-01-01', 'guarantees_party_id' => $s['locataire']->id]);
    C::payer($this, $s['org'], $s['bail'], 70000, ['received_on' => '2026-11-10'])->assertCreated();
    $dossier = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], [$s['ids'][1]])->assertCreated()->json('data.id');
    $this->postJson(X::url($s['org'], "/cases/{$dossier}/acts"), ['type' => 'call', 'performed_on' => '2026-11-16', 'note' => 'Message laissé'])->assertCreated();

    $reponse = $this->getJson(compte($s))
        ->assertOk()
        ->assertJsonPath('data.party.id', $s['locataire']->id)
        ->assertJsonPath('data.tenant_since', '2026-01-01')
        ->assertJsonPath('data.balance_due.amount', 140000)
        ->assertJsonPath('data.oldest_due_date', '2026-10-05')
        ->assertJsonPath('data.days_overdue', 42)
        ->assertJsonPath('data.last_payment', ['amount' => ['amount' => 70000, 'currency' => 'EUR'], 'received_on' => '2026-11-10', 'method' => 'transfer'])
        ->assertJsonPath('data.next_installment', null)
        ->assertJsonPath('data.on_time', ['on_time' => 0, 'total' => 3])
        ->assertJsonCount(1, 'data.leases')
        ->assertJsonPath('data.leases.0.lease.id', $s['bail']->id)
        ->assertJsonCount(2, 'data.leases.0.receivables')
        ->assertJsonPath('data.leases.0.receivables.0.rent.amount', 65000)
        ->assertJsonPath('data.leases.0.receivables.0.charges.amount', 5000)
        ->assertJsonPath('data.leases.0.rent.rent.amount', 65000)
        ->assertJsonPath('data.leases.0.deposit_held.amount', 0)
        ->assertJsonPath('data.leases.0.guarantors.0.party_id', $garant->id)
        ->assertJsonPath('data.leases.0.insured_until', null)
        ->assertJsonPath('data.leases.0.case.id', $dossier)
        ->assertJsonPath('data.leases.0.next_step', 'first_reminder');

    expect(array_column($reponse->json('data.leases.0.timeline'), 'type'))->toBe(['installment', 'installment', 'call'])
        ->and($reponse->json('data.leases.0.timeline.2.note'))->toBe('Message laissé')
        ->and($reponse->json('data.leases.0.timeline.2.author'))->toBeString()
        ->and($reponse->headers->get('Cache-Control'))->toContain('no-store');
});

it('compte à l’heure une échéance payée au plus tard le jour dit', function (): void {
    $s = X::impayes($this);
    C::payer($this, $s['org'], $s['bail'], 70000, ['received_on' => '2026-09-05'])->assertCreated();
    C::payer($this, $s['org'], $s['bail'], 70000, ['received_on' => '2026-11-10'])->assertCreated();

    $this->getJson(compte($s))->assertOk()->assertJsonPath('data.on_time', ['on_time' => 1, 'total' => 3]);
});

it('cache les garants au comptable', function (): void {
    $s = X::impayes($this);
    X::basculer($this, $s['org']);
    $comptable = L::membre($s['org'], MemberRole::Accountant);

    $this->actingAs($comptable)->getJson(compte($s))->assertOk()->assertJsonPath('data.leases.0.guarantors', null);
});

it('limite au bail demandé et refuse un bail qui n’est pas le sien', function (): void {
    $s = X::impayes($this);
    ['bail' => $autre] = C::bail($s['org']);
    X::basculer($this, $s['org']);

    $this->getJson(compte($s, '?lease='.$s['bail']->id))->assertOk()->assertJsonCount(1, 'data.leases');
    $this->getJson(compte($s, '?lease='.$autre->id))->assertNotFound()->assertJsonPath('code', 'recovery_lease_not_of_debtor');
    $this->getJson(compte($s, '?lease=1'))->assertUnprocessable();
});

it('refuse le compte sans session et ne montre jamais un locataire d’une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);

    $this->getJson(X::url($s['org'], "/debtors/{$etrangere['locataire']->id}/account"))->assertNotFound()->assertJsonPath('code', 'party_not_found');

    X::basculer($this, $s['org']);
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(compte($etrangere))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(compte($s))->assertUnauthorized();
});
