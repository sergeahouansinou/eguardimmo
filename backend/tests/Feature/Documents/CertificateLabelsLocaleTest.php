<?php

declare(strict_types=1);

use App\Modules\Documents\Actions\FlagCertificateDeadlines;
use App\Modules\Documents\Events\CertificateDeadlineReached;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Lang;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    $this->travelTo('2026-06-01 10:00:00');
    D::semer();
    $this->org = D::organisation();
    $this->url = D::url($this->org, '/certificates');
    $this->actingAs(D::titulaire($this->org));
    $this->corps = [
        'subject_type' => 'organization',
        'subject_id' => $this->org->id,
        'certificate_type_term_id' => D::type('boiler_service'),
        'issued_on' => '2025-07-01',
        'expires_on' => '2026-07-01',
    ];
});

it('rend le type de pièce dans la langue demandée', function (string $entete, string $attendu): void {
    $id = $this->postJson($this->url, $this->corps)->assertCreated()->json('data.id');

    $this->getJson("{$this->url}/{$id}", ['Accept-Language' => $entete])
        ->assertOk()
        ->assertJsonPath('data.type.label', $attendu);
})->with([
    'français' => ['fr', 'Entretien de la chaudière'],
    'anglais' => ['en', 'Boiler service'],
    'langue inconnue' => ['de', 'Entretien de la chaudière'],
]);

it('garde le libellé français dans le rappel d\'échéance, quelle que soit la langue courante', function (): void {
    $this->postJson($this->url, $this->corps)->assertCreated();
    Event::fake([CertificateDeadlineReached::class]);
    Lang::setLocale('en');

    expect(app(FlagCertificateDeadlines::class)->handle(CarbonImmutable::parse('2026-06-01')))->toBe(1);

    Event::assertDispatched(CertificateDeadlineReached::class, fn (CertificateDeadlineReached $rappel): bool => $rappel->typeLabel === 'Entretien de la chaudière');
});
