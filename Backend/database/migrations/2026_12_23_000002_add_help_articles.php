<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

/** The articles behind Help & Support in the app. Every line is one step. */
return new class extends Migration
{
    private const ARTICLES = [
        ['Classes', 'How do I join a class?', [
            'Ask your teacher for the class code.',
            'Open Classes and tap +.',
            'Enter the code and tap Join class.',
        ]],
        ['Assignments', 'How do I hand in my work?', [
            'Open your class and tap Assignments.',
            'Choose the assignment.',
            'Upload a file, or paste a link to a Google Doc that your teacher can open.',
            'Tap Submit work. You can take it back with Unsubmit until it is graded.',
        ]],
        ['Attendance', 'How do I take attendance?', [
            'Open your class and tap Attendance.',
            'Everybody starts as present. Tap a student to change it to late or absent.',
            'Tap Submit attendance. You can change it later the same way.',
        ]],
        ['Assignments', 'How do I create an assignment?', [
            'Open your class, tap Assignments, then tap +.',
            'Add a title, instructions, points and a due date.',
            'Tap Publish to share it now, or Save draft to finish it later.',
        ]],
        ['Grades', 'How do I grade work and export grades?', [
            'Open an assignment and tap a student who turned in work.',
            'Enter a score and feedback, then tap Save grade.',
            'To export, open Grades in your class and tap the download button.',
        ]],
        ['Classes', 'How do I add students to a class?', [
            'Open your class, tap Student Directory, then tap +.',
            'Share the join code, invite students by email, or import a CSV file with their email addresses.',
        ]],
        ['Account', 'I forgot my password', [
            'On the sign-in screen, tap Forgot password.',
            'Open the link we email you and choose a new password.',
            'No email on your account? Ask your school office to reset it.',
        ]],
    ];

    public function up(): void
    {
        foreach (self::ARTICLES as [$category, $title, $steps]) {
            DB::table('help_articles')->updateOrInsert(['title' => $title], [
                'category' => $category,
                'content' => implode("\n", $steps),
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }
    }

    public function down(): void
    {
        DB::table('help_articles')->whereIn('title', array_column(self::ARTICLES, 1))->delete();
    }
};
