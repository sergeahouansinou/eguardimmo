<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\Lang;
use Illuminate\Support\Facades\Route;

const URL_JETON = '/api/v1/auth/token';
const EMAIL_REQUIS_FR = 'Le champ adresse e-mail est obligatoire.';
const EMAIL_REQUIS_EN = 'The email address field is required.';

beforeEach(function (): void {
    app()->setLocale('fr');
});

it('répond en français sans en-tête Accept-Language', function (): void {
    $this->flushHeaders()->withServerVariables(['HTTP_ACCEPT_LANGUAGE' => ''])
        ->postJson(URL_JETON, [])
        ->assertUnprocessable()
        ->assertHeader('Content-Language', 'fr')
        ->assertJsonPath('errors.email.0', EMAIL_REQUIS_FR);
});

it('choisit la langue d\'après Accept-Language, avec repli français', function (string $entete, string $langue, string $message): void {
    $this->postJson(URL_JETON, [], ['Accept-Language' => $entete])
        ->assertUnprocessable()
        ->assertHeader('Content-Language', $langue)
        ->assertJsonPath('errors.email.0', $message);
})->with([
    'français' => ['fr', 'fr', EMAIL_REQUIS_FR],
    'français régional' => ['fr-CA,fr;q=0.9', 'fr', EMAIL_REQUIS_FR],
    'anglais' => ['en', 'en', EMAIL_REQUIS_EN],
    'anglais régional' => ['en-GB,en;q=0.9', 'en', EMAIL_REQUIS_EN],
    'français préféré à l\'anglais' => ['en;q=0.5, fr;q=0.9', 'fr', EMAIL_REQUIS_FR],
    'langue inconnue puis anglais' => ['de-DE, en;q=0.5', 'en', EMAIL_REQUIS_EN],
    'langue inconnue' => ['de-DE,de;q=0.9', 'fr', EMAIL_REQUIS_FR],
    'joker' => ['*', 'fr', EMAIL_REQUIS_FR],
    'valeur illisible' => [';;;,,', 'fr', EMAIL_REQUIS_FR],
]);

it('annonce la langue et fait varier le cache, y compris sur un refus d\'authentification', function (): void {
    $reponse = $this->getJson('/api/v1/me', ['Accept-Language' => 'en'])
        ->assertUnauthorized()
        ->assertHeader('Content-Language', 'en');

    expect($reponse->baseResponse->getVary())->toContain('Accept-Language');

    $this->actingAs(User::factory()->create())
        ->getJson('/api/v1/me', ['Accept-Language' => 'en'])
        ->assertOk()
        ->assertHeader('Content-Language', 'en');
});

it('ne traduit que la requête : la locale de l\'application, des dates et des documents reste française', function (): void {
    Route::middleware('api')->get('/api/v1/sonde-langue', fn (): array => [
        'traduction' => Lang::getLocale(),
        'application' => app()->getLocale(),
        'date' => now()->parse('2026-03-15')->translatedFormat('F'),
    ]);

    $this->getJson('/api/v1/sonde-langue', ['Accept-Language' => 'en'])
        ->assertOk()
        ->assertExactJson(['traduction' => 'en', 'application' => 'fr', 'date' => 'mars']);
});

it('ne laisse pas la langue d\'une requête à la suivante, même après une erreur', function (): void {
    Route::middleware('api')->get('/api/v1/sonde-panne', fn () => throw new RuntimeException('panne'));

    $this->postJson(URL_JETON, [], ['Accept-Language' => 'en'])->assertJsonPath('errors.email.0', EMAIL_REQUIS_EN);
    expect(Lang::getLocale())->toBe('fr')
        ->and(__('validation.required', ['attribute' => 'nom']))->toBe('Le champ nom est obligatoire.');

    $this->getJson('/api/v1/sonde-panne', ['Accept-Language' => 'en'])->assertInternalServerError()->assertHeader('Content-Language', 'en');
    expect(Lang::getLocale())->toBe('fr');

    $this->postJson(URL_JETON, [])->assertHeader('Content-Language', 'fr')->assertJsonPath('errors.email.0', EMAIL_REQUIS_FR);
});

it('traduit en anglais toutes les règles du cadriciel et les clés propres au français', function (): void {
    $anglais = Arr::dot(require lang_path('en/validation.php'));
    $francais = Arr::dot(require lang_path('fr/validation.php'));
    $cadriciel = Arr::dot(require base_path('vendor/laravel/framework/src/Illuminate/Translation/lang/en/validation.php'));
    $reglesDuCadriciel = array_filter(array_keys($cadriciel), fn (string $cle): bool => ! str_starts_with($cle, 'custom.') && $cle !== 'attributes');

    expect(array_values(array_diff(array_keys($francais), array_keys($anglais))))->toBe([])
        ->and(array_values(array_diff($reglesDuCadriciel, array_keys($anglais))))->toBe([])
        ->and(array_keys((require lang_path('en/validation.php'))['attributes']))
        ->toBe(array_keys((require lang_path('fr/validation.php'))['attributes']));
});
