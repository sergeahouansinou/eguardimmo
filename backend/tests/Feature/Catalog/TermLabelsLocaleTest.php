<?php

declare(strict_types=1);

use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\Models\Term;
use App\Modules\Catalog\Models\TermOverride;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Catalog\Support\PlatformTerms;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Lang;
use Tests\Feature\Catalog\CatalogContext as C;

it('déclare un libellé français et un libellé anglais pour chaque terme de plateforme', function (): void {
    foreach (PlatformTerms::all() as $ligne) {
        $nom = "{$ligne['vocabulary']->value}.{$ligne['key']}";

        expect(array_keys($ligne['labels']))->toBe(['en', 'fr'], $nom);

        foreach ($ligne['labels'] as $libelle) {
            expect(trim($libelle))->not->toBe('', $nom)
                ->and(mb_strlen($libelle))->toBeLessThanOrEqual(120, $nom);
        }
    }
});

it('sème les deux libellés de chaque terme', function (): void {
    C::semer();

    $valeurs = Term::query()->get();

    expect($valeurs)->toHaveCount(count(PlatformTerms::all()));

    foreach ($valeurs as $valeur) {
        expect(array_keys($valeur->labels))->toEqualCanonicalizing(['en', 'fr'], "{$valeur->vocabulary}.{$valeur->key}");
    }
});

it('complète un terme déjà semé en français seul, sans toucher aux surcharges ni aux termes d\'une organisation', function (): void {
    C::semer();
    $org = C::organisation();
    $artisan = Term::query()->where('vocabulary', 'contact_category')->where('key', 'craftsman')->firstOrFail();
    DB::table('terms')->where('id', $artisan->id)->update(['labels' => json_encode(['fr' => 'Artisan'])]);
    $surcharge = C::dans($org, fn (): TermOverride => TermOverride::query()->create(['term_id' => $artisan->id, 'labels' => ['fr' => 'Prestataire'], 'hidden' => false, 'position' => null]));
    $propre = Term::factory()->create(['organization_id' => $org->id, 'vocabulary' => VocabularyKey::ContactCategory->value, 'key' => 'plombier', 'labels' => ['fr' => 'Plombier']]);

    C::semer();

    expect($artisan->refresh()->labels)->toBe(['en' => 'Tradesperson', 'fr' => 'Artisan'])
        ->and(C::dans($org, fn (): ?array => TermOverride::query()->findOrFail($surcharge->id)->labels))->toBe(['fr' => 'Prestataire'])
        ->and($propre->refresh()->labels)->toBe(['fr' => 'Plombier']);
});

it('ne réécrit rien quand il est relancé', function (): void {
    C::semer();
    $journal = AuditLog::query()->count();

    C::semer();

    expect($journal)->toBeGreaterThan(0)
        ->and(AuditLog::query()->count())->toBe($journal);
});

it('rend la carte des libellés au complet quelle que soit la langue demandée', function (string $langue): void {
    C::semer();
    $org = C::organisation();

    $this->actingAs(C::titulaire($org))
        ->getJson(C::url($org, '/vocabularies/contact_category/terms'), ['Accept-Language' => $langue])
        ->assertOk()
        ->assertJsonPath('data.0.labels.fr', 'Commissaire de justice')
        ->assertJsonPath('data.0.labels.en', 'Judicial officer (bailiff)');
})->with(['fr', 'en', 'de']);

it('rend le libellé de la langue courante, et le français à défaut', function (): void {
    C::semer();
    $org = C::organisation();
    $propre = Term::factory()->create(['organization_id' => $org->id, 'vocabulary' => VocabularyKey::ContactCategory->value, 'key' => 'plombier', 'labels' => ['fr' => 'Plombier']]);
    $artisan = Term::query()->where('vocabulary', 'contact_category')->where('key', 'craftsman')->value('id');
    $lire = fn (string $id, ?string $langue = null): string => C::dans($org, fn (): string => app(TermDirectory::class)->find($id, VocabularyKey::ContactCategory)->label($langue));

    Lang::setLocale('en');

    expect($lire($artisan))->toBe('Tradesperson')
        ->and($lire($artisan, 'fr'))->toBe('Artisan')
        ->and($lire($propre->id))->toBe('Plombier');

    Lang::setLocale('de');

    expect($lire($artisan))->toBe('Artisan');
});
