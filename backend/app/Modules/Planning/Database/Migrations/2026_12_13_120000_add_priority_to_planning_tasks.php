<?php

declare(strict_types=1);

use App\Modules\Planning\Enums\TaskPriority;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('planning_tasks', function (Blueprint $table): void {
            $table->string('priority', 8)->default(TaskPriority::Normal->value);
        });

        Checks::add('planning_tasks', 'priority', Checks::enum('priority', TaskPriority::class));
    }

    public function down(): void
    {
        Schema::table('planning_tasks', function (Blueprint $table): void {
            $table->dropColumn('priority');
        });
    }
};
