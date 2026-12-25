import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../services/data.dart';
import '../services/files.dart';
import 'ui.dart';

/// The last part of an address, shown when the original file name isn't known.
String fileNameOf(String url) {
  final parts = Uri.tryParse(url)?.pathSegments.where((p) => p.isNotEmpty).toList() ?? [];
  return parts.isEmpty ? url : parts.last;
}

/// "PDF", "DOC", … on a colored square.
class FileBadge extends StatelessWidget {
  const FileBadge(this.url, {super.key});

  final String url;

  @override
  Widget build(BuildContext context) {
    final name = fileNameOf(url).toLowerCase();
    final type = name.contains('.') ? name.split('.').last : '';
    final (label, tone) = switch (type) {
      'pdf' => ('PDF', Tone.danger),
      'doc' || 'docx' || 'txt' => ('DOC', Tone.info),
      'ppt' || 'pptx' => ('PPT', Tone.warning),
      'xls' || 'xlsx' || 'csv' => ('XLS', Tone.success),
      'mp4' || 'mov' => ('VID', Tone.info),
      'png' || 'jpg' || 'jpeg' || 'webp' => ('IMG', Tone.warning),
      _ => ('LINK', Tone.info),
    };
    return SquareBadge(tone: tone, child: Text(label));
  }
}

/// One uploaded file, added or removed.
class FileAttachment extends StatefulWidget {
  const FileAttachment({required this.url, required this.onChanged, this.hint = 'PDF, document, image or video', super.key});

  final String? url;
  final ValueChanged<String?> onChanged;
  final String hint;

  @override
  State<FileAttachment> createState() => _FileAttachmentState();
}

class _FileAttachmentState extends State<FileAttachment> with Busy {
  String? _name;

  void _change(String? url) {
    widget.onChanged(url);
    AppForm.changed(context);
  }

  Future<void> _add() => run(() async {
        final file = await Files.instance.pick();
        if (file == null) return;
        final url = await upload(file);
        if (!mounted) return;
        _name = file.name;
        _change(url);
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final url = widget.url;
    if (url != null) {
      return ListCard(
        children: [
          RowTile(
            leading: FileBadge(_name ?? url),
            title: _name ?? fileNameOf(url),
            subtitle: 'Uploaded',
            trailing: IconButton(
              tooltip: 'Remove file',
              onPressed: () => _change(null),
              icon: const Icon(Icons.close, size: 20),
            ),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      child: InkWell(
        onTap: busy ? null : _add,
        borderRadius: BorderRadius.circular(Corner.m),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Space.l),
          decoration: BoxDecoration(border: Border.all(color: c.fieldBorder), borderRadius: BorderRadius.circular(Corner.m)),
          child: Column(
            spacing: Space.xs,
            children: [
              if (busy)
                const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.4))
              else
                Icon(Icons.upload_file, color: c.primaryText),
              Text(
                busy ? 'Uploading…' : 'Tap to upload a file',
                style: context.text.labelLarge!.copyWith(color: c.primaryText),
              ),
              Note(widget.hint, center: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the file and link that belong to an assignment or a piece of work.
class AttachedLinks extends StatefulWidget {
  const AttachedLinks({this.fileUrl, this.linkUrl, super.key});

  /// Those of something the API sent with these two under [fileKey] and `google_doc_url`.
  AttachedLinks.of(Json source, {String fileKey = 'file_url', super.key})
      : fileUrl = source[fileKey],
        linkUrl = source['google_doc_url'];

  final Object? fileUrl;
  final Object? linkUrl;

  bool get isEmpty => textOr(fileUrl).isEmpty && textOr(linkUrl).isEmpty;

  @override
  State<AttachedLinks> createState() => _AttachedLinksState();
}

class _AttachedLinksState extends State<AttachedLinks> with Busy {
  @override
  Widget build(BuildContext context) {
    final file = textOr(widget.fileUrl);
    final link = textOr(widget.linkUrl);
    return ListCard(
      children: [
        for (final (url, title) in [(file, 'Attached file'), (link, 'Google Doc')])
          if (url.isNotEmpty)
            RowTile(
              leading: FileBadge(url),
              title: title,
              subtitle: url == file ? fileNameOf(url) : 'Opens in your browser',
              trailing: Icon(Icons.open_in_new, size: 20, color: context.colors.primaryText),
              onTap: () => run(() => Files.instance.openLink(url)),
            ),
      ],
    );
  }
}
