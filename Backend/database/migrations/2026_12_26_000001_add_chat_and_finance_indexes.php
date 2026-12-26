<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/** Keeps chat and finance quick as the school grows. PostgreSQL makes no indexes for foreign keys by itself. */
return new class extends Migration
{
    private const INDEXES = [
        'messages' => [['conversation_id', 'created_at', 'id']], // the newest of a conversation, and what is unread
        'conversation_participants' => [['user_id']], // everyone's own conversations
        'fee_invoices' => [['branch_id', 'due_date'], ['student_id']],
        'fee_payments' => [['fee_invoice_id']],
        'expenses' => [['branch_id', 'incurred_on']],
    ];

    public function up(): void
    {
        foreach (self::INDEXES as $table => $indexes) {
            Schema::table($table, fn (Blueprint $t) => array_map(fn (array $columns) => $t->index($columns), $indexes));
        }
    }

    public function down(): void
    {
        foreach (self::INDEXES as $table => $indexes) {
            Schema::table($table, fn (Blueprint $t) => array_map(fn (array $columns) => $t->dropIndex($columns), $indexes));
        }
    }
};
