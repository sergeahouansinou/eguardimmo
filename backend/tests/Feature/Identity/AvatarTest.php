<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Listeners\PurgeAvatarOfDeletedAccount;
use App\Modules\Identity\Models\User;
use App\Shared\Audit\AuditLog;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

beforeEach(function (): void {
    Storage::fake('avatars');
    $this->compte = User::factory()->create();
    $this->jeton = $this->compte->createToken('iPhone', ['mobile'])->plainTextToken;
    $this->envoyer = function (UploadedFile $fichier, ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton)->post('/api/v1/me/avatar', ['file' => $fichier], ['Accept' => 'application/json']);
    };
    $this->appeler = function (string $methode, ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton)->json($methode, '/api/v1/me/avatar');
    };
    $this->enBase = fn (?User $compte = null): ?string => User::query()->findOrFail(($compte ?? $this->compte)->id)->avatar_file_id;
});

it('refuse sans jeton : 401 en lecture, dépôt et suppression', function (): void {
    $this->getJson('/api/v1/me/avatar')->assertUnauthorized();
    $this->post('/api/v1/me/avatar', ['file' => UploadedFile::fake()->image('a.png', 100, 100)], ['Accept' => 'application/json'])->assertUnauthorized();
    $this->deleteJson('/api/v1/me/avatar')->assertUnauthorized();
});

it('refuse un jeton opérateur', function (): void {
    $operateur = $this->compte->createToken('console', ['operator'])->plainTextToken;

    ($this->appeler)('GET', $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    ($this->envoyer)(UploadedFile::fake()->image('a.png', 100, 100), $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    ($this->appeler)('DELETE', $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});

it('répond 404 quand il n\'y a pas de photo, et /me annonce avatar_url null', function (): void {
    ($this->appeler)('GET')->assertNotFound()->assertJsonPath('code', 'avatar_not_found');
    ($this->appeler)('DELETE')->assertOk()->assertJsonPath('data.avatar_url', null);
    $this->withToken($this->jeton)->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.avatar_url', null);
});

it('dépose une photo, la sert en image privée sous un nom régénéré et l\'annonce dans /me', function (): void {
    $reponse = ($this->envoyer)(UploadedFile::fake()->image('photo-de-jeanne.png', 300, 200))->assertOk();
    $fichier = ($this->enBase)();
    $attendu = '/api/v1/me/avatar?v='.$fichier;

    expect($fichier)->not->toBeNull()->and($reponse->json('data.avatar_url'))->toBe($attendu)
        ->and(Storage::disk('avatars')->allFiles())->toBe([$fichier])
        ->and(AuditLog::query()->where('action', 'identity.avatar.updated')->where('actor_user_id', $this->compte->id)->count())->toBe(1)
        ->and(AuditLog::query()->where('action', 'identity.user.updated')->count())->toBe(0);

    $lecture = ($this->appeler)('GET')->assertOk()->assertHeader('Content-Type', 'image/png')->assertHeader('X-Content-Type-Options', 'nosniff');
    expect($lecture->headers->get('Cache-Control'))->toContain('private')->not->toContain('public')
        ->and($lecture->headers->get('Vary'))->toBe('Authorization')
        ->and($lecture->headers->get('Content-Security-Policy'))->toBe("default-src 'none'; sandbox")
        ->and(getimagesizefromstring((string) $lecture->getContent())[0])->toBe(300);
    $this->withToken($this->jeton)->getJson('/api/v1/me')->assertJsonPath('data.avatar_url', $attendu);
});

it('accepte JPEG, PNG et WebP', function (string $nom, string $type): void {
    ($this->envoyer)(UploadedFile::fake()->image($nom, 120, 120))->assertOk();

    ($this->appeler)('GET')->assertOk()->assertHeader('Content-Type', $type);
})->with([['p.jpg', 'image/jpeg'], ['p.png', 'image/png'], ['p.webp', 'image/webp']]);

it('réduit à 1024 px et réencode sans les octets ajoutés : photo de 3000 x 2000', function (): void {
    ($this->envoyer)(UploadedFile::fake()->image('grande.jpg', 3000, 2000))->assertOk();

    $taille = getimagesizefromstring((string) ($this->appeler)('GET')->getContent());
    expect($taille[0])->toBe(1024)->and($taille[1])->toBe(683);
});

dataset('fichiers refusés', [
    'code PHP' => [fn () => UploadedFile::fake()->createWithContent('photo.jpg', '<?php system($_GET["c"]); ?>')],
    'GIF piégé' => [fn () => UploadedFile::fake()->createWithContent('photo.png', "GIF89a\x01\x00\x01\x00<?php system('id'); ?>")],
    'SVG' => [fn () => UploadedFile::fake()->createWithContent('photo.png', '<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"><rect width="10" height="10"/></svg>')],
    'HTML' => [fn () => UploadedFile::fake()->createWithContent('photo.png', '<html><script>alert(1)</script></html>')],
    'PNG polyglotte' => [fn () => UploadedFile::fake()->createWithContent('photo.png', (string) UploadedFile::fake()->image('a.png', 100, 100)->getContent()."<?php system('id'); ?>")],
    'texte' => [fn () => UploadedFile::fake()->createWithContent('photo.png', 'ceci est du texte')],
    'GIF' => [fn () => UploadedFile::fake()->image('photo.gif', 100, 100)],
    'plus de 2 Mo' => [fn () => UploadedFile::fake()->image('lourde.png', 100, 100)->size(3000)],
    'trop petite' => [fn () => UploadedFile::fake()->image('minuscule.png', 10, 10)],
    'trop grande' => [fn () => UploadedFile::fake()->image('immense.png', 5000, 40)],
]);

it('refuse sur le contenu et non sur l\'extension, sans toucher à la photo en place', function (Closure $fichier): void {
    ($this->envoyer)(UploadedFile::fake()->image('a.png', 100, 100))->assertOk();
    $avant = ($this->enBase)();

    ($this->envoyer)($fichier())->assertUnprocessable()->assertJsonValidationErrors('file');

    expect(($this->enBase)())->toBe($avant)->and(Storage::disk('avatars')->allFiles())->toBe([$avant]);
})->with('fichiers refusés');

it('refuse un dépôt sans fichier', function (): void {
    $this->withToken($this->jeton)->postJson('/api/v1/me/avatar', [])->assertUnprocessable()->assertJsonValidationErrors('file');
});

it('remplace la photo en effaçant l\'ancienne, puis la retire', function (): void {
    ($this->envoyer)(UploadedFile::fake()->image('un.png', 100, 100))->assertOk();
    $premier = (string) ($this->enBase)();

    ($this->envoyer)(UploadedFile::fake()->image('deux.png', 100, 100))->assertOk();
    $second = (string) ($this->enBase)();

    expect($second)->not->toBe($premier)->and(Storage::disk('avatars')->allFiles())->toBe([$second])
        ->and(AuditLog::query()->where('action', 'identity.avatar.updated')->count())->toBe(2);

    ($this->appeler)('DELETE')->assertOk()->assertJsonPath('data.avatar_url', null);

    expect(($this->enBase)())->toBeNull()->and(Storage::disk('avatars')->allFiles())->toBe([])
        ->and(AuditLog::query()->where('action', 'identity.avatar.removed')->count())->toBe(1);
    ($this->appeler)('GET')->assertNotFound();
});

it('ne laisse jamais un compte lire, remplacer ou retirer la photo d\'un autre', function (): void {
    ($this->envoyer)(UploadedFile::fake()->image('a.png', 100, 100))->assertOk();
    $photo = (string) ($this->enBase)();
    $voisin = User::factory()->create();
    $jetonVoisin = $voisin->createToken('Pixel', ['mobile'])->plainTextToken;

    ($this->appeler)('GET', $jetonVoisin)->assertNotFound();
    $this->withToken($jetonVoisin)->getJson('/api/v1/me')->assertJsonPath('data.avatar_url', null);
    ($this->appeler)('DELETE', $jetonVoisin)->assertOk();
    ($this->envoyer)(UploadedFile::fake()->image('b.png', 80, 80), $jetonVoisin)->assertOk();

    expect(($this->enBase)())->toBe($photo)->and(($this->enBase)($voisin))->not->toBe($photo)
        ->and(Storage::disk('avatars')->exists($photo))->toBeTrue()
        ->and(strlen((string) ($this->appeler)('GET')->getContent()))->toBe(Storage::disk('avatars')->size($photo));
});

it('efface la photo d\'un compte supprimé', function (): void {
    ($this->envoyer)(UploadedFile::fake()->image('a.png', 100, 100))->assertOk();
    $photo = (string) ($this->enBase)();

    app(PurgeAvatarOfDeletedAccount::class)->handle(new AccountDeleted($this->compte->id));

    expect(($this->enBase)())->toBeNull()->and(Storage::disk('avatars')->exists($photo))->toBeFalse()
        ->and(AuditLog::query()->where('action', 'identity.avatar.removed')->sole()->metadata)->toMatchArray(['reason' => 'account_deleted']);
});

it('limite le débit des dépôts : onze envois en une minute, le onzième est refusé', function (): void {
    foreach (range(1, 10) as $essai) {
        ($this->envoyer)(UploadedFile::fake()->image('a.png', 40, 40))->assertOk();
    }

    ($this->envoyer)(UploadedFile::fake()->image('a.png', 40, 40))->assertTooManyRequests();
});
