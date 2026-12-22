<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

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
        $path = $file->store('uploads/'.$request->user()->id, config('filesystems.uploads'));
        abort_if($path === false, 500, 'The file could not be stored.');

        return response()->json([
            'url' => $disk->url($path),
            'name' => $file->getClientOriginalName(),
            'size' => $file->getSize(),
            'mime_type' => $file->getMimeType(),
        ], 201);
    }
}
