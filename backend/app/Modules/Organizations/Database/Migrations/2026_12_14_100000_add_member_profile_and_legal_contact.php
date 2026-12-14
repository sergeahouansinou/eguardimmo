<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('organization_members', function (Blueprint $table): void {
            $table->string('civility', 8)->nullable();
            $table->string('job_title', 120)->nullable();
        });

        Schema::table('organization_legal_identities', function (Blueprint $table): void {
            $table->string('phone', 32)->nullable();
            $table->string('contact_email', 120)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('organization_members', function (Blueprint $table): void {
            $table->dropColumn(['civility', 'job_title']);
        });

        Schema::table('organization_legal_identities', function (Blueprint $table): void {
            $table->dropColumn(['phone', 'contact_email']);
        });
    }
};
