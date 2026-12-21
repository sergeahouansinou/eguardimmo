<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Planning\Models\PlanningEvent;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->actingAs($this->titulaire);
});

/**
 * @param  array<string, mixed>  $corps
 * @return array<string, mixed>
 */
function visite(array $corps = []): array
{
    return P::evenement(['kind' => 'visit', 'title' => 'Visite A12', ...$corps]);
}

/**
 * @param  array<string, mixed>  $corps
 * @return array<string, mixed>
 */
function creerVisiteApi(array $corps = []): array
{
    return test()->postJson(P::url(test()->org, '/events'), visite($corps))->assertCreated()->json('data');
}

it('crée une visite avec statut planifié par défaut et coordonnées du prospect', function (): void {
    $donnees = creerVisiteApi(['duration_minutes' => 45, 'prospect_name' => 'Marie Koffi', 'prospect_phone' => '+229 01 02 03 04', 'prospect_email' => 'marie@example.com']);

    expect($donnees)->toMatchArray([
        'kind' => 'visit', 'duration_minutes' => 45, 'visit_status' => 'planned', 'visit_report' => null, 'visit_reported_at' => null,
        'prospect_name' => 'Marie Koffi', 'prospect_phone' => '+229 01 02 03 04', 'prospect_email' => 'marie@example.com', 'lock_version' => 1,
    ]);
    expect($this->getJson(P::url($this->org, "/events/{$donnees['id']}"))->assertOk()->json('data'))->toMatchArray(['visit_status' => 'planned', 'prospect_name' => 'Marie Koffi', 'duration_minutes' => 45]);
});

it('rend les champs de visite nuls pour un événement qui n\'est pas une visite', function (): void {
    $donnees = $this->postJson(P::url($this->org, '/events'), P::evenement())->assertCreated()->json('data');

    expect($donnees)->toMatchArray(['duration_minutes' => null, 'visit_status' => null, 'visit_report' => null, 'visit_reported_at' => null, 'prospect_name' => null, 'prospect_phone' => null, 'prospect_email' => null]);
});

it('refuse les champs de visite sur un autre type d\'événement', function (string $champ, mixed $valeur): void {
    $this->postJson(P::url($this->org, '/events'), P::evenement([$champ => $valeur]))->assertUnprocessable()->assertJsonValidationErrors([$champ]);
    expect(C::dans($this->org, fn (): int => PlanningEvent::query()->count()))->toBe(0);
})->with([
    'durée' => ['duration_minutes', 30],
    'statut' => ['visit_status', 'confirmed'],
    'compte rendu' => ['visit_report', 'Très intéressée'],
    'nom' => ['prospect_name', 'Marie Koffi'],
    'téléphone' => ['prospect_phone', '0102030405'],
    'e-mail' => ['prospect_email', 'marie@example.com'],
]);

it('refuse ces champs en modification d\'un événement qui n\'est pas une visite, ou quand il cesse d\'en être une', function (): void {
    $rdv = $this->postJson(P::url($this->org, '/events'), P::evenement())->assertCreated()->json('data');
    $this->patchJson(P::url($this->org, "/events/{$rdv['id']}"), ['lock_version' => 1, 'prospect_name' => 'Marie'])->assertUnprocessable()->assertJsonValidationErrors(['prospect_name']);

    $visite = creerVisiteApi(['prospect_name' => 'Marie Koffi']);
    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 1, 'kind' => 'appointment'])->assertUnprocessable()->assertJsonValidationErrors(['kind']);
    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 1, 'kind' => 'appointment', 'prospect_name' => null])->assertUnprocessable()->assertJsonValidationErrors(['kind']);
    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 1, 'kind' => 'appointment', 'prospect_name' => null, 'visit_status' => null])->assertOk()
        ->assertJsonPath('data.kind', 'appointment')->assertJsonPath('data.visit_status', null)->assertJsonPath('data.prospect_name', null);
});

it('valide durée, statut, longueurs, e-mail et texte brut', function (string $champ, mixed $valeur): void {
    $this->postJson(P::url($this->org, '/events'), visite([$champ => $valeur]))->assertUnprocessable()->assertJsonValidationErrors([$champ]);
})->with([
    'durée trop courte' => ['duration_minutes', 4],
    'durée trop longue' => ['duration_minutes', 481],
    'durée non entière' => ['duration_minutes', 'abc'],
    'statut inconnu' => ['visit_status', 'maybe'],
    'compte rendu trop long' => ['visit_report', str_repeat('a', 2001)],
    'compte rendu HTML' => ['visit_report', 'a <b>b</b>'],
    'nom trop long' => ['prospect_name', str_repeat('a', 121)],
    'nom HTML' => ['prospect_name', '<script>x</script>'],
    'téléphone trop long' => ['prospect_phone', str_repeat('1', 31)],
    'téléphone HTML' => ['prospect_phone', '01<02'],
    'e-mail invalide' => ['prospect_email', 'pas-un-email'],
    'e-mail trop long' => ['prospect_email', str_repeat('a', 250).'@x.fr'],
]);

it('pose la date du compte rendu quand il devient non vide, la change à chaque nouveau texte et l\'efface quand il est retiré', function (): void {
    $visite = creerVisiteApi();
    $url = P::url($this->org, "/events/{$visite['id']}");

    $this->patchJson($url, ['lock_version' => 1, 'visit_status' => 'confirmed'])->assertOk()->assertJsonPath('data.visit_status', 'confirmed')->assertJsonPath('data.visit_reported_at', null);

    $this->travelTo(CarbonImmutable::parse('2026-12-01 16:00:00', 'UTC'));
    $this->patchJson($url, ['lock_version' => 2, 'visit_status' => 'done', 'visit_report' => 'Dossier à compléter.'])->assertOk()
        ->assertJsonPath('data.visit_report', 'Dossier à compléter.')->assertJsonPath('data.visit_status', 'done')
        ->assertJsonPath('data.visit_reported_at', CarbonImmutable::parse('2026-12-01 16:00:00', 'UTC')->toIso8601String());

    $this->travelTo(CarbonImmutable::parse('2026-12-02 10:00:00', 'UTC'));
    $this->patchJson($url, ['lock_version' => 3, 'title' => 'Visite A12 (suite)'])->assertOk()->assertJsonPath('data.visit_reported_at', CarbonImmutable::parse('2026-12-01 16:00:00', 'UTC')->toIso8601String());
    $this->patchJson($url, ['lock_version' => 4, 'visit_report' => 'Locataire intéressé.'])->assertOk()->assertJsonPath('data.visit_reported_at', CarbonImmutable::parse('2026-12-02 10:00:00', 'UTC')->toIso8601String());
    $this->patchJson($url, ['lock_version' => 5, 'visit_report' => '   '])->assertOk()->assertJsonPath('data.visit_report', null)->assertJsonPath('data.visit_reported_at', null);
});

it('crée une visite déjà compte rendue avec sa date de compte rendu', function (): void {
    $donnees = creerVisiteApi(['visit_status' => 'no_show', 'visit_report' => 'Absent au rendez-vous.']);

    expect($donnees['visit_status'])->toBe('no_show')->and($donnees['visit_reported_at'])->toBe('2026-11-20T09:00:00+00:00');
});

it('remet le statut planifié quand une visite reçoit un statut nul', function (): void {
    $visite = creerVisiteApi(['visit_status' => 'confirmed']);

    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 1, 'visit_status' => null])->assertOk()->assertJsonPath('data.visit_status', 'planned');
});

it('transforme un événement en visite avec le statut planifié', function (): void {
    $rdv = $this->postJson(P::url($this->org, '/events'), P::evenement())->assertCreated()->json('data');

    $this->patchJson(P::url($this->org, "/events/{$rdv['id']}"), ['lock_version' => 1, 'kind' => 'visit', 'prospect_name' => 'Marie'])->assertOk()
        ->assertJsonPath('data.kind', 'visit')->assertJsonPath('data.visit_status', 'planned')->assertJsonPath('data.prospect_name', 'Marie');
});

it('annule une visite en gardant ses champs, qui restent lisibles', function (): void {
    $visite = creerVisiteApi(['duration_minutes' => 30, 'prospect_name' => 'Marie Koffi']);

    $this->postJson(P::url($this->org, "/events/{$visite['id']}/cancel"))->assertOk()
        ->assertJsonPath('data.prospect_name', 'Marie Koffi')->assertJsonPath('data.duration_minutes', 30)->assertJsonPath('data.visit_status', 'planned');
    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 2, 'visit_status' => 'done'])->assertConflict()->assertJsonPath('code', 'planning_event_cancelled');
});

it('expose durée, statut et nom du prospect dans la liste, sans compte rendu ni coordonnées', function (): void {
    creerVisiteApi(['duration_minutes' => 60, 'visit_status' => 'confirmed', 'prospect_name' => 'Marie Koffi', 'prospect_phone' => '0102030405', 'prospect_email' => 'marie@example.com', 'visit_report' => 'Secret']);
    $this->postJson(P::url($this->org, '/events'), P::evenement(['title' => 'Syndic']))->assertCreated();

    $liste = $this->getJson(P::url($this->org, '/events?from=2026-12-01&to=2026-12-02'))->assertOk()->json('data');
    $visite = collect($liste)->firstWhere('kind', 'visit');
    $autre = collect($liste)->firstWhere('kind', 'appointment');

    expect($visite)->toMatchArray(['duration_minutes' => 60, 'visit_status' => 'confirmed', 'prospect_name' => 'Marie Koffi'])
        ->and($visite)->not->toHaveKeys(['prospect_phone', 'prospect_email', 'visit_report', 'visit_reported_at'])
        ->and($autre)->toMatchArray(['duration_minutes' => null, 'visit_status' => null, 'prospect_name' => null]);
});

it('filtre la liste par statut de visite', function (): void {
    creerVisiteApi(['title' => 'V planifiée']);
    creerVisiteApi(['title' => 'V confirmée', 'visit_status' => 'confirmed']);
    creerVisiteApi(['title' => 'V faite', 'visit_status' => 'done']);
    $this->postJson(P::url($this->org, '/events'), P::evenement(['title' => 'Syndic']))->assertCreated();

    $titres = fn (string $filtre): array => array_column($this->getJson(P::url($this->org, "/events?from=2026-12-01&to=2026-12-02{$filtre}"))->assertOk()->json('data'), 'title');

    expect($titres('&visit_status=confirmed'))->toBe(['V confirmée'])
        ->and($titres('&visit_status=planned&kind=visit'))->toBe(['V planifiée'])
        ->and($titres('&visit_status=no_show'))->toBe([])
        ->and($titres(''))->toHaveCount(4);

    $this->getJson(P::url($this->org, '/events?from=2026-12-01&to=2026-12-02&visit_status=inconnu'))->assertUnprocessable()->assertJsonValidationErrors(['visit_status']);
});

it('masque compte rendu et coordonnées du prospect dans le journal d\'audit', function (): void {
    $visite = creerVisiteApi(['prospect_name' => 'Zoé Lanvin', 'prospect_phone' => '0611223344', 'prospect_email' => 'zoe.lanvin@example.com', 'visit_report' => 'Revenu confidentiel élevé']);
    $this->patchJson(P::url($this->org, "/events/{$visite['id']}"), ['lock_version' => 1, 'prospect_name' => 'Zoé Dupré', 'visit_report' => 'Vente de sa voiture'])->assertOk();
    $audit = json_encode(AuditLog::query()->where('subject_id', $visite['id'])->get()->toArray(), JSON_THROW_ON_ERROR);

    foreach (['Zoé', 'Lanvin', 'Dupré', '0611223344', 'zoe.lanvin', 'confidentiel', 'voiture'] as $secret) {
        expect($audit)->not->toContain($secret);
    }
    expect(AuditLog::query()->where('subject_id', $visite['id'])->count())->toBe(2);
});

it('ne laisse ni lire ni modifier la visite d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $etrangere = P::creerEvenement($autre, ['kind' => 'visit', 'visit_status' => 'planned', 'prospect_name' => 'Étranger']);
    $url = P::url($this->org, "/events/{$etrangere->id}");

    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'planning_event_not_found');
    $this->patchJson($url, ['lock_version' => 1, 'visit_status' => 'done'])->assertNotFound()->assertJsonPath('code', 'planning_event_not_found');
    expect(array_column($this->getJson(P::url($this->org, '/events?from=2026-12-01&to=2026-12-02&visit_status=planned'))->assertOk()->json('data'), 'event_id'))->toBe([]);
    expect(C::dans($autre, fn (): ?string => PlanningEvent::query()->find($etrangere->id)?->visit_status?->value))->toBe('planned');
});

it('exige un jeton et un rôle d\'écriture pour les champs de visite, la lecture restant ouverte au comptable', function (): void {
    $visite = creerVisiteApi(['prospect_name' => 'Marie Koffi']);
    $url = P::url($this->org, "/events/{$visite['id']}");

    auth()->forgetGuards();
    $this->postJson(P::url($this->org, '/events'), visite())->assertUnauthorized();
    $this->patchJson($url, ['lock_version' => 1, 'visit_status' => 'done'])->assertUnauthorized();
    $this->getJson(P::url($this->org, '/events?from=2026-12-01&to=2026-12-02&visit_status=planned'))->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson($url)->assertOk()->assertJsonPath('data.prospect_name', 'Marie Koffi');
    $this->postJson(P::url($this->org, '/events'), visite())->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->patchJson($url, ['lock_version' => 1, 'visit_status' => 'done'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->patchJson($url, ['lock_version' => 1, 'visit_status' => 'done'])->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});
