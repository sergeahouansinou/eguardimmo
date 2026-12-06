<?php

declare(strict_types=1);

use Illuminate\Support\Arr;
use Illuminate\Support\Facades\Lang;
use Illuminate\Support\Facades\Validator;

it('traduit en français chaque clé du cadriciel avec les mêmes variables', function (string $fichier): void {
    $cadriciel = require base_path("vendor/laravel/framework/src/Illuminate/Translation/lang/en/{$fichier}.php");
    $anglais = Arr::dot(Arr::except($cadriciel, ['custom', 'attributes']));
    $francais = Arr::dot(require lang_path("fr/{$fichier}.php"));
    $variables = function (string $message): array {
        preg_match_all('/:[A-Za-z_]+/', $message, $trouvees);
        $uniques = array_values(array_unique($trouvees[0]));
        sort($uniques);

        return $uniques;
    };

    $manquantes = array_keys(array_diff_key($anglais, $francais));
    $ecarts = [];

    foreach (array_intersect_key($anglais, $francais) as $cle => $message) {
        if ($variables($message) !== $variables($francais[$cle])) {
            $ecarts[$cle] = ['en' => $variables($message), 'fr' => $variables($francais[$cle])];
        }
    }

    expect($anglais)->not->toBeEmpty()
        ->and($manquantes)->toBe([])
        ->and($ecarts)->toBe([]);
})->with(['validation', 'passwords']);

it('affiche un message français au lieu de la clé brute', function (mixed $valeur, string $regle, string $message): void {
    Lang::setLocale('fr');

    $validation = Validator::make(['champ' => $valeur], ['champ' => $regle]);

    expect($validation->errors()->first('champ'))->toBe($message);
})->with([
    'entier' => ['abc', 'integer', 'Le champ champ doit être un nombre entier.'],
    'maximum numérique' => [12, 'integer|max:10', 'Le champ champ ne doit pas être supérieur à 10.'],
    'intervalle de caractères' => ['a', 'string|between:2,5', 'Le champ champ doit contenir entre 2 et 5 caractères.'],
    'date postérieure' => ['2026-01-01', 'date|after:2026-02-01', 'Le champ champ doit être une date postérieure à 2026-02-01.'],
]);

it('traduit les statuts de réinitialisation du mot de passe', function (): void {
    Lang::setLocale('fr');

    expect(__('passwords.sent'))->toBe('Nous vous avons envoyé par e-mail le lien de réinitialisation de votre mot de passe.')
        ->and(__('passwords.token'))->toBe("Ce lien de réinitialisation du mot de passe n'est pas valide.");
});
