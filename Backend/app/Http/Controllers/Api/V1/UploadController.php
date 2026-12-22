<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/**
 * Stores a file and returns its URL, to be sent back as `file_url` / `attachment_url`
 * on submissions, assignments, materials and messages.
 */
class UploadController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $request->validate([
            'file' => ['required', 'file', 'max:20480', 'mimes:pdf,doc,docx,ppt,pptx,xls,xlsx,csv,txt,png,jpg,jpeg,webp,mp4,mov'],
        ]);

        $file = $request->file('file');
        $disk = Storage::disk(config('filesystems.uploads'));
        // The random folder keeps the link from being guessed. The file keeps its own name, which people see in
        // the app and when they download it. Supabase only accepts plain letters, digits and a few signs in it.
        $name = trim(preg_replace('/[^A-Za-z0-9_-]+/', '-', Str::ascii(pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME))), '-');
        $path = $file->storeAs(
            'uploads/'.$request->user()->id.'/'.Str::random(24),
            (Str::limit($name, 60, '') ?: 'file').'.'.$file->extension(),
            config('filesystems.uploads'),
        );
        abort_if($path === false, 500, 'The file could not be stored.');

        return response()->json([
            'url' => $disk->url($path),
            'name' => $file->getClientOriginalName(),
            'size' => $file->getSize(),
            'mime_type' => $file->getMimeType(),
        ], 201);
    }
}
