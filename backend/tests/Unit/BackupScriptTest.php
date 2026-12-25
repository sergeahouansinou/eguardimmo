<?php

declare(strict_types=1);

use Symfony\Component\Process\Process;

/**
 * @param  list<string>  $dossiers
 * @return list<string>
 */
function dossiersSauvegardes(array $dossiers): array
{
    $base = sys_get_temp_dir().'/sauvegarde-'.bin2hex(random_bytes(6));

    foreach ($dossiers as $dossier) {
        mkdir("{$base}/shared/storage/app/{$dossier}", 0700, true);
        file_put_contents("{$base}/shared/storage/app/{$dossier}/piece", 'x');
    }

    $script = dirname(__DIR__, 3).'/deploy/scripts/backup.sh';
    $resultat = new Process(['bash', '-c', 'set -euo pipefail; eval "$(sed -n \'/^archive_documents()/,/^}/p\' "$SCRIPT")"; archive_documents | tar -tzf -'], env: ['SCRIPT' => $script, 'BASE' => $base]);
    $resultat->run();

    expect($resultat->isSuccessful())->toBeTrue($resultat->getErrorOutput());

    return array_values(array_filter(explode("\n", $resultat->getOutput()), fn (string $ligne): bool => str_ends_with($ligne, '/piece')));
}

it('sauvegarde tous les dossiers de fichiers privés, pièces des demandes d\'agence comprises', function (): void {
    $dossiers = ['documents', 'private', 'listing-photos', 'listing-videos', 'organization-applications'];

    expect(dossiersSauvegardes($dossiers))->toEqualCanonicalizing(array_map(fn (string $d): string => "{$d}/piece", $dossiers));
});

it('n\'échoue pas quand un dossier n\'existe pas encore sur le serveur', function (): void {
    expect(dossiersSauvegardes(['documents', 'private']))->toEqualCanonicalizing(['documents/piece', 'private/piece']);
});

it('crée à l\'installation chaque dossier sauvegardé', function (): void {
    expect((string) file_get_contents(dirname(__DIR__, 3).'/deploy/scripts/install.sh'))->toContain('"$BASE/shared/storage/app/organization-applications"');
});
