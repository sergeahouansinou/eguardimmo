<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Reporting\Models\LeaseAttestation;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesSecurityContext as X;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    config(['reporting.gotenberg.url' => 'http://gotenberg.test']);
    $this->org = C::organisation();
    I::identite($this->org);
    ['bail' => $this->bail, 'locataire' => $this->locataire] = C::bail($this->org);
    C::emises($this->org, $this->bail, $this);
    C::payer($this, $this->org, $this->bail, 70000)->assertCreated();
    $this->actingAs(L::titulaire($this->org));
});

function attester(object $test, array $corps, ?string $cle = null, ?string $bail = null): TestResponse
{
    return $test->json('POST', R::url($test->org, '/leases/'.($bail ?? $test->bail->id).'/attestations'), $corps, ['Idempotency-Key' => $cle ?? 'cle-'.bin2hex(random_bytes(8))]);
}

function loyerNovembre(): array
{
    return ['type' => 'rent', 'period_start' => '2026-11-01', 'period_end' => '2026-11-30'];
}

it('émet une attestation de loyer : montants exacts, numéro continu, PDF scellé, audit', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $premiere = attester($this, loyerNovembre())->assertCreated();

    $premiere->assertJsonPath('data.number', 'ATT-000001')
        ->assertJsonPath('data.type', 'rent')
        ->assertJsonPath('data.lease_id', $this->bail->id)
        ->assertJsonPath('data.period', ['start' => '2026-11-01', 'end' => '2026-11-30'])
        ->assertJsonPath('data.as_of', null)
        ->assertJsonPath('data.currency', 'EUR')
        ->assertJsonPath('data.totals.rent', ['amount' => 65000, 'currency' => 'EUR'])
        ->assertJsonPath('data.totals.charges', ['amount' => 5000, 'currency' => 'EUR'])
        ->assertJsonPath('data.totals.total', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.tenants.0.party_id', $this->locataire->id)
        ->assertJsonPath('data.unit.address.city', fn (mixed $v): bool => is_string($v));

    expect($premiere->json('data.lease_reference'))->toBe($this->bail->reference)
        ->and($premiere->json('data.issued_at'))->toBeString()
        ->and(array_keys($premiere->json('data')))->toBe(['id', 'number', 'type', 'lease_id', 'lease_reference', 'period', 'as_of', 'currency', 'totals', 'tenants', 'unit', 'issued_at']);

    $deuxieme = attester($this, [...loyerNovembre(), 'period_start' => '2026-11-10'])->assertCreated();
    expect($deuxieme->json('data.number'))->toBe('ATT-000002');

    $pdf = $this->get(R::url($this->org, '/attestations/'.$premiere->json('data.id').'/pdf'))->assertOk();
    $contenu = $pdf->streamedContent();
    expect($pdf->headers->get('Content-Type'))->toContain('application/pdf')
        ->and($contenu)->not->toBe('')
        ->and(str_starts_with($contenu, '%PDF'))->toBeTrue();

    $actions = R::dans($this->org, fn () => AuditLog::query()->whereIn('action', ['reporting.attestation.issued', 'reporting.attestation.downloaded'])->pluck('action')->all());
    expect($actions)->toContain('reporting.attestation.issued', 'reporting.attestation.downloaded')
        ->and(R::dans($this->org, fn () => DB::table('lease_attestation_sequences')->value('last_value')))->toBe(2);
});

it('émet une attestation de domicile pour un locataire présent au bail signé', function (): void {
    $reponse = attester($this, ['type' => 'residence'])->assertCreated();

    $reponse->assertJsonPath('data.number', 'ATT-000001')
        ->assertJsonPath('data.type', 'residence')
        ->assertJsonPath('data.period', null)
        ->assertJsonPath('data.as_of', '2026-11-16')
        ->assertJsonPath('data.totals', null)
        ->assertJsonPath('data.tenants.0.party_id', $this->locataire->id);

    attester($this, ['type' => 'residence', 'as_of' => '2026-03-01'])->assertCreated()->assertJsonPath('data.as_of', '2026-03-01');
});

it('rejoue une demande identique sans second numéro et refuse la même clé pour une autre demande', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $premiere = attester($this, loyerNovembre(), 'cle-rejeu-0001')->assertCreated();
    $rejeu = attester($this, loyerNovembre(), 'cle-rejeu-0001')->assertOk();

    expect($rejeu->json('data.id'))->toBe($premiere->json('data.id'))
        ->and(R::dans($this->org, fn () => LeaseAttestation::query()->count()))->toBe(1)
        ->and(R::dans($this->org, fn () => DB::table('lease_attestation_sequences')->value('last_value')))->toBe(1);

    attester($this, ['type' => 'residence'], 'cle-rejeu-0001')->assertStatus(409)->assertJsonPath('code', 'attestation_idempotency_key_reused');
});

it('refuse sans en-tête Idempotency-Key', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $this->json('POST', R::url($this->org, "/leases/{$this->bail->id}/attestations"), loyerNovembre())
        ->assertStatus(422)->assertJsonPath('code', 'report_idempotency_key_required');
});

it('valide les champs : période, bornes, type et champs interdits', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    attester($this, ['type' => 'rent'])->assertStatus(422)->assertJsonValidationErrors(['period_start', 'period_end']);
    attester($this, ['type' => 'autre'])->assertStatus(422)->assertJsonValidationErrors(['type']);
    attester($this, ['type' => 'rent', 'period_start' => '2026-11-30', 'period_end' => '2026-11-01'])->assertStatus(422)->assertJsonValidationErrors(['period_start']);
    attester($this, ['type' => 'rent', 'period_start' => '2026-11-01', 'period_end' => '2027-03-01'])->assertStatus(422)->assertJsonValidationErrors(['period_end']);
    attester($this, ['type' => 'rent', 'period_start' => '2024-01-01', 'period_end' => '2026-12-04'])->assertStatus(422)->assertJsonValidationErrors(['period_end']);
    attester($this, ['type' => 'residence', 'as_of' => '2027-01-01'])->assertStatus(422)->assertJsonValidationErrors(['as_of']);
    attester($this, ['type' => 'residence', 'period_start' => '2026-11-01'])->assertStatus(422)->assertJsonValidationErrors(['period_start']);
    attester($this, ['type' => 'rent', 'period_start' => '2025-12-01', 'period_end' => '2026-11-30'])->assertStatus(422)->assertJsonPath('code', 'attestation_period_invalid');
});

it('refuse une attestation de loyer sans aucun encaissement imputé', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    attester($this, ['type' => 'rent', 'period_start' => '2026-06-01', 'period_end' => '2026-06-30'])
        ->assertStatus(422)->assertJsonPath('code', 'attestation_nothing_paid');

    expect(R::dans($this->org, fn () => LeaseAttestation::query()->count()))->toBe(0);
});

it('refuse une attestation de domicile sans locataire présent ou hors du bail', function (): void {
    attester($this, ['type' => 'residence', 'as_of' => '2025-12-01'])->assertStatus(422)->assertJsonPath('code', 'attestation_not_resident');

    ['bail' => $fini] = C::bail($this->org, ['starts_on' => '2025-01-01', 'ends_on' => '2026-06-01', 'signed_on' => '2024-12-15']);
    attester($this, ['type' => 'residence'], null, $fini->id)->assertStatus(422)->assertJsonPath('code', 'attestation_not_resident');

    $brouillon = L::bail($this->org, ['status' => 'draft', 'signed_on' => null, 'starts_on' => '2026-01-01']);
    attester($this, ['type' => 'residence'], null, $brouillon->id)->assertStatus(422)->assertJsonPath('code', 'attestation_not_resident');
});

it('annule tout quand le PDF est indisponible : 503, aucun numéro consommé', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    C::$panneGotenberg = true;
    attester($this, loyerNovembre())->assertStatus(503);
    C::$panneGotenberg = false;

    expect(R::dans($this->org, fn () => LeaseAttestation::query()->count()))->toBe(0);
    attester($this, loyerNovembre())->assertCreated()->assertJsonPath('data.number', 'ATT-000001');
});

it('liste les attestations de l\'organisation, filtrées par bail et par type, la plus récente d\'abord', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $loyer = attester($this, loyerNovembre())->assertCreated()->json('data.id');
    $this->travelTo('2026-12-06 10:00:00');
    $domicile = attester($this, ['type' => 'residence'])->assertCreated()->json('data.id');
    ['bail' => $autre] = C::bail($this->org);
    $autreId = attester($this, ['type' => 'residence'], null, $autre->id)->assertCreated()->json('data.id');

    $tout = $this->getJson(R::url($this->org, '/attestations'))->assertOk();
    $duBail = $this->getJson(R::url($this->org, "/leases/{$this->bail->id}/attestations"))->assertOk();
    $filtre = $this->getJson(R::url($this->org, "/attestations?lease={$autre->id}"))->assertOk();
    $typee = $this->getJson(R::url($this->org, '/attestations?type=rent'))->assertOk();

    expect(array_column($tout->json('data'), 'id'))->toBe([$autreId, $domicile, $loyer])
        ->and(array_column($duBail->json('data'), 'id'))->toBe([$domicile, $loyer])
        ->and(array_column($filtre->json('data'), 'id'))->toBe([$autreId])
        ->and(array_column($typee->json('data'), 'id'))->toBe([$loyer]);

    $page = $this->getJson(R::url($this->org, '/attestations?per_page=2'))->assertOk();
    expect($page->json('data'))->toHaveCount(2)->and($page->json('meta.next_cursor'))->toBeString();
    $suite = $this->getJson(R::url($this->org, '/attestations?per_page=2&cursor='.$page->json('meta.next_cursor')))->assertOk();
    expect(array_column($suite->json('data'), 'id'))->toBe([$loyer]);

    $this->getJson(R::url($this->org, '/attestations?type=autre'))->assertStatus(422);
});

it('401 sans jeton sur chaque route', function (): void {
    auth()->forgetGuards();
    $id = (string) Str::uuid();

    $this->postJson(R::url($this->org, "/leases/{$id}/attestations"), loyerNovembre(), ['Idempotency-Key' => 'cle-sans-jeton'])->assertUnauthorized();
    $this->getJson(R::url($this->org, '/attestations'))->assertUnauthorized();
    $this->getJson(R::url($this->org, "/leases/{$id}/attestations"))->assertUnauthorized();
    $this->getJson(R::url($this->org, "/attestations/{$id}/pdf"))->assertUnauthorized();
});

it('403 pour le rôle comptable sur chaque route', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $id = attester($this, loyerNovembre())->assertCreated()->json('data.id');
    X::changer();
    $this->actingAs(L::membre($this->org, MemberRole::Accountant));

    attester($this, loyerNovembre())->assertForbidden();
    $this->getJson(R::url($this->org, '/attestations'))->assertForbidden();
    $this->getJson(R::url($this->org, "/leases/{$this->bail->id}/attestations"))->assertForbidden();
    $this->getJson(R::url($this->org, "/attestations/{$id}/pdf"))->assertForbidden();
});

it('un gestionnaire émet et télécharge', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    X::changer();
    $this->actingAs(L::membre($this->org, MemberRole::Manager));

    $id = attester($this, loyerNovembre())->assertCreated()->json('data.id');
    $this->get(R::url($this->org, "/attestations/{$id}/pdf"))->assertOk();
});

it('404 pour le bail et le PDF d\'une autre organisation, et pour un bail inconnu', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $id = attester($this, loyerNovembre())->assertCreated()->json('data.id');

    $autre = C::organisation(nom: 'Autre agence');
    I::identite($autre);
    X::changer();
    $this->actingAs(L::titulaire($autre));

    attester($this, loyerNovembre(), null, $this->bail->id)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->get(R::url($autre, "/attestations/{$id}/pdf"))->assertNotFound()->assertJsonPath('code', 'attestation_not_found');
    $this->json('POST', R::url($autre, "/leases/{$this->bail->id}/attestations"), loyerNovembre(), ['Idempotency-Key' => 'cle-autre-org-1'])->assertNotFound()->assertJsonPath('code', 'lease_not_found');
    expect($this->getJson(R::url($autre, '/attestations'))->assertOk()->json('data'))->toBe([]);
    $this->json('POST', R::url($autre, '/leases/'.Str::uuid().'/attestations'), loyerNovembre(), ['Idempotency-Key' => 'cle-autre-org-2'])->assertNotFound()->assertJsonPath('code', 'lease_not_found');
});

it('ne modifie ni ne supprime jamais une attestation émise', function (): void {
    $this->travelTo('2026-12-05 10:00:00');
    $id = attester($this, loyerNovembre())->assertCreated()->json('data.id');
    $attestation = R::dans($this->org, fn () => LeaseAttestation::query()->findOrFail($id));

    expect(fn () => R::dans($this->org, fn () => $attestation->update(['number' => 'ATT-999999'])))->toThrow(LogicException::class)
        ->and(fn () => R::dans($this->org, fn () => $attestation->delete()))->toThrow(LogicException::class);
});
