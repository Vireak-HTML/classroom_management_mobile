<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/**
 * Supabase serves every table in this schema on its own public API, to anyone who has the
 * project's public key. The apps only use the Laravel API, so nobody else gets access.
 * Laravel is not affected: it connects as the owner of the tables.
 */
return new class extends Migration
{
    public function up(): void
    {
        if (DB::getDriverName() !== 'pgsql') {
            return;
        }

        $schema = DB::scalar('select current_schema()');
        $quote = fn (string $name) => '"'.str_replace('"', '""', $name).'"';

        foreach (DB::select('select tablename from pg_tables where schemaname = ? and tableowner = current_user', [$schema]) as $table) {
            DB::statement("alter table {$quote($schema)}.{$quote($table->tablename)} enable row level security");
        }

        foreach (DB::select("select rolname from pg_roles where rolname in ('anon', 'authenticated')") as $role) {
            foreach (['tables', 'sequences'] as $kind) {
                DB::statement("revoke all on all {$kind} in schema {$quote($schema)} from {$role->rolname}");
                // Tables that later migrations create.
                DB::statement("alter default privileges in schema {$quote($schema)} revoke all on {$kind} from {$role->rolname}");
            }
        }
    }

    public function down(): void
    {
        // Nothing depends on the tables being open, so a rollback leaves them closed.
    }
};
