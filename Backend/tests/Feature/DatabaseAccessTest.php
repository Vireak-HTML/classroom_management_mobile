<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class DatabaseAccessTest extends TestCase
{
    use RefreshDatabase;

    /** Supabase shows tables without row level security to anyone with the project's public key. */
    public function test_every_table_has_row_level_security(): void
    {
        if (DB::getDriverName() !== 'pgsql') {
            $this->markTestSkipped('Only Postgres has row level security.');
        }

        $open = DB::table('pg_tables')->whereRaw('schemaname = current_schema()')->where('rowsecurity', false)->pluck('tablename')->all();

        $this->assertSame([], $open, 'Enable row level security in the migration that creates these tables.');
    }
}
