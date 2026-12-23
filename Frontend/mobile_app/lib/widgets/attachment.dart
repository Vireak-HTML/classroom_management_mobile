import 'package:material_ui/material_ui.dart';

import '../services/data.dart';
import '../services/files.dart';
import 'loads.dart';
import 'ui.dart';

bool isWebLink(String text) {
  final uri = Uri.tryParse(text.trim());
  return uri != null && const ['http', 'https'].contains(uri.scheme) && uri.host.contains('.');
}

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
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.background(context.colors), borderRadius: BorderRadius.circular(12)),
      child: Text(
        label,
        textScaler: TextScaler.noScaling,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: tone.foreground(context.colors)),
      ),
    );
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

  Future<void> _add() => run(() async {
        final file = await Files.instance.pick();
        if (file == null) return;
        final url = await upload(file);
        _name = file.name;
        widget.onChanged(url);
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final url = widget.url;
    if (url != null) {
      return AppCard(
        padding: EdgeInsets.zero,
        child: RowTile(
          leading: FileBadge(_name ?? url),
          title: _name ?? fileNameOf(url),
          subtitle: 'Uploaded',
          trailing: IconButton(
            tooltip: 'Remove file',
            onPressed: () => widget.onChanged(null),
            icon: const Icon(Icons.close, size: 20),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      child: InkWell(
        onTap: busy ? null : _add,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(border: Border.all(color: c.border, width: 1.5), borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Text(
                busy ? 'Uploading…' : 'Tap to upload a file',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.primaryText),
              ),
              const SizedBox(height: 4),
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

  final Object? fileUrl;
  final Object? linkUrl;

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
              trailing: Icon(Icons.open_in_new, size: 18, color: context.colors.primaryText),
              onTap: () => run(() => Files.instance.openLink(url)),
            ),
      ],
    );
  }
}
