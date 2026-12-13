<?php

declare(strict_types=1);

use App\Modules\Documents\Models\StoredFile;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\Organization;
use App\Shared\Audit\AuditLog;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    Storage::fake('documents');
    config(['documents.malware.scanner' => 'none']);
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->url = "/api/v1/org/{$this->org->id}/logo";
});

function imageLogo(string $nom = 'logo.png', int $largeur = 120, int $hauteur = 60): UploadedFile
{
    return UploadedFile::fake()->image($nom, $largeur, $hauteur);
}

function logoEnBase(Organization $organisation): ?string
{
    return Organization::query()->findOrFail($organisation->id)->logo_file_id;
}

it('protège le logo : 401 sans session, 404 hors organisation, 403 en écriture pour un gestionnaire ou un comptable', function (): void {
    $this->postJson($this->url, ['file' => imageLogo()])->assertUnauthorized();
    $this->get($this->url)->assertUnauthorized();
    $this->deleteJson($this->url)->assertUnauthorized();

    $this->actingAs(D::titulaire(D::organisation()));
    $this->postJson($this->url, ['file' => imageLogo()])->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->getJson($this->url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->deleteJson($this->url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    foreach ([MemberRole::Manager, MemberRole::Accountant] as $role) {
        D::changerDeCompte($this, D::membre($this->org, $role));
        $this->postJson($this->url, ['file' => imageLogo()])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
        $this->deleteJson($this->url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    expect(logoEnBase($this->org))->toBeNull();
});

it('dépose un logo, le sert en image privée à tout membre et l\'annonce dans l\'organisation et les profils', function (): void {
    $this->actingAs($this->titulaire);

    $reponse = $this->postJson($this->url, ['file' => imageLogo()])->assertOk();
    $fichier = logoEnBase($this->org);
    $attendu = "/api/v1/org/{$this->org->id}/logo?v={$fichier}";

    expect($fichier)->not->toBeNull()
        ->and($reponse->json('data.logo_url'))->toBe($attendu)
        ->and(AuditLog::query()->where('action', 'organizations.logo.updated')->count())->toBe(1);
    $this->getJson("/api/v1/org/{$this->org->id}")->assertJsonPath('data.logo_url', $attendu);
    expect(collect($this->getJson('/api/v1/me/profiles')->json('data'))->firstWhere('space', 'organization')['meta']['logo'])->toBe($attendu);

    D::changerDeCompte($this, D::membre($this->org, MemberRole::Accountant));
    $image = $this->get($attendu)->assertOk();

    expect($image->headers->get('Content-Type'))->toBe('image/png')
        ->and($image->headers->get('X-Content-Type-Options'))->toBe('nosniff')
        ->and($image->headers->get('Content-Disposition'))->toBe('inline')
        ->and($image->headers->get('Content-Security-Policy'))->toBe("default-src 'none'; sandbox")
        ->and($image->headers->get('Cache-Control'))->toContain('private')
        ->and(imagecreatefromstring((string) $image->getContent()))->not->toBeFalse();
});

it('refuse ce qui n\'est pas une image acceptée, quel que soit son nom, sans rien changer', function (): void {
    $this->actingAs($this->titulaire);
    $this->postJson($this->url, ['file' => imageLogo()])->assertOk();
    $avant = logoEnBase($this->org);

    $refus = [
        D::pdf('logo.png'),
        UploadedFile::fake()->createWithContent('logo.png', "GIF89a\x01\x00\x01\x00<?php system('id'); ?>"),
        UploadedFile::fake()->image('logo.gif', 50, 50),
        UploadedFile::fake()->createWithContent('logo.png', (string) imageLogo()->getContent()."<?php system('id'); ?>"),
        UploadedFile::fake()->createWithContent('logo.png', '<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"><rect width="10" height="10"/></svg>'),
        UploadedFile::fake()->createWithContent('logo.png', '<html><script>alert(1)</script></html>'),
        imageLogo('enorme.png', 2001, 10),
        UploadedFile::fake()->image('lourd.png', 100, 100)->size(3000),
    ];

    foreach ($refus as $fichier) {
        $this->postJson($this->url, ['file' => $fichier])->assertUnprocessable()->assertJsonValidationErrors(['file']);
    }

    $this->postJson($this->url, [])->assertUnprocessable()->assertJsonValidationErrors(['file']);
    expect(logoEnBase($this->org))->toBe($avant);
});

it('remplace le logo en purgeant l\'ancien fichier, puis le retire', function (): void {
    $this->actingAs($this->titulaire);
    $this->postJson($this->url, ['file' => imageLogo()])->assertOk();
    $premier = (string) logoEnBase($this->org);
    $chemin = D::dans($this->org, fn () => StoredFile::query()->findOrFail($premier)->path);

    $this->postJson($this->url, ['file' => imageLogo('nouveau.webp')])->assertOk();
    $second = (string) logoEnBase($this->org);

    expect($second)->not->toBe($premier)
        ->and(Storage::disk('documents')->exists($chemin))->toBeFalse();

    $this->deleteJson($this->url)->assertOk()->assertJsonPath('data.logo_url', null);

    expect(logoEnBase($this->org))->toBeNull()
        ->and(AuditLog::query()->where('action', 'organizations.logo.removed')->count())->toBe(1);
    $this->getJson($this->url)->assertNotFound()->assertJsonPath('code', 'logo_not_found');
    $this->deleteJson($this->url)->assertOk();
    expect(AuditLog::query()->where('action', 'organizations.logo.removed')->count())->toBe(1);
});
