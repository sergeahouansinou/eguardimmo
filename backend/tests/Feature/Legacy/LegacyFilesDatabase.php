<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Schema;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;

/**
 * Tables de l'ancienne base qui désignent des fichiers, et dossier copié de l'ancien serveur (storage/app et public/uploads).
 */
final class LegacyFilesDatabase
{
    public const string PDF = "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n";

    public static function prepare(): string
    {
        $racine = storage_path('framework/testing/legacy-files-'.bin2hex(random_bytes(6)));
        File::ensureDirectoryExists($racine);
        config()->set('documents.legacy_files_path', $racine);

        Schema::connection('legacy')->table('receipts', function (Blueprint $t): void {
            $t->string('quittance_archive_path')->nullable();
            $t->string('quittance_archive_hash')->nullable();
        });
        Schema::connection('legacy')->table('user_announce', function (Blueprint $t): void {
            $t->string('termination_summary_path')->nullable();
        });
        Ancienne::table('announce_images', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('announce_id');
            $t->string('image')->nullable();
            $t->string('created_at')->nullable();
        });
        Ancienne::table('users', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->string('id_card_file')->nullable();
            $t->string('picture')->nullable();
            $t->string('deleted_at')->nullable();
        });
        Ancienne::table('tenants', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('user_id')->nullable();
            $t->unsignedBigInteger('agency_id')->nullable();
            $t->string('deleted_at')->nullable();
        });
        Ancienne::table('agencies', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('owner_id')->nullable();
            $t->string('logo')->nullable();
            $t->boolean('is_deleted')->default(false);
        });
        Ancienne::table('agency_applications', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('approved_agency_id')->nullable();
        });
        Ancienne::table('agency_application_documents', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('application_id');
            $t->string('type');
            $t->string('path');
            $t->string('created_at')->nullable();
        });
        Ancienne::table('legal_documents', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            foreach (['lease_id', 'tenant_id', 'announce_id', 'announce_unit_id', 'agency_id'] as $colonne) {
                $t->unsignedBigInteger($colonne)->nullable();
            }
            foreach (['name', 'original_name', 'file_path', 'created_at'] as $colonne) {
                $t->string($colonne)->nullable();
            }
        });

        foreach (['recovery_actions' => 'pdf_path', 'inspections' => 'report_pdf', 'inspection_item_images' => 'path', 'invoices' => 'pdf_path', 'videos' => 'video_path', 'adcards' => 'filename'] as $table => $colonne) {
            Ancienne::table($table, function (Blueprint $t) use ($colonne): void {
                $t->unsignedBigInteger('id')->primary();
                $t->string($colonne)->nullable();
            });
        }

        return $racine;
    }

    public static function file(string $racine, string $chemin, string $contenu): string
    {
        File::ensureDirectoryExists(dirname("{$racine}/{$chemin}"));
        File::put("{$racine}/{$chemin}", $contenu);

        return $contenu;
    }

    public static function png(int $rouge = 200): string
    {
        $image = imagecreatetruecolor(4, 4);
        imagefill($image, 0, 0, (int) imagecolorallocate($image, $rouge, 10, 10));
        ob_start();
        imagepng($image);

        return (string) ob_get_clean();
    }

    public static function pdf(string $marque): string
    {
        return str_replace('%%EOF', "% {$marque}\n%%EOF", self::PDF);
    }
}
