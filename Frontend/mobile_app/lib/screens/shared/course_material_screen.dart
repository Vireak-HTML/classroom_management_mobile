import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../services/files.dart';
import '../../widgets/attachment.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

const materialTypes = {
  'reading': 'Reading',
  'slides': 'Slides',
  'video': 'Video',
  'handout': 'Handout',
  'syllabus': 'Syllabus',
};

/// Files of a class, grouped by unit. Its teacher can also add, change and delete them.
class CourseMaterialScreen extends StatefulWidget {
  const CourseMaterialScreen({required this.schoolClass, super.key});

  final Json schoolClass;

  @override
  State<CourseMaterialScreen> createState() => _CourseMaterialScreenState();
}

class _CourseMaterialScreenState extends State<CourseMaterialScreen> with Loads, Busy {
  List<Json> _materials = [];
  String _type = '';
  String _search = '';

  String get _path => '/classes/${widget.schoolClass['id']}/materials';

  @override
  Future<VoidCallback> fetch() async {
    final materials = asMaps(await Api.instance.get(_path));
    return () => _materials = materials;
  }

  Future<void> _menu(Json m) async {
    final action = await choose(
      context,
      title: textOr(m['title']),
      options: const {'open': 'Open', 'edit': 'Edit', 'delete': 'Delete'},
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'open':
        await _openFile(m);
      case 'edit':
        await open<void>(MaterialFormScreen(schoolClass: widget.schoolClass, material: m));
      case 'delete':
        final sure = await confirm(
          context,
          title: 'Delete this material?',
          message: 'Students will no longer see "${m['title']}".',
          action: 'Delete',
        );
        if (sure && await run(() => Api.instance.delete('$_path/${m['id']}'))) await reload(quiet: true);
    }
  }

  Future<void> _openFile(Json m) => run(() => Files.instance.openLink(textOr(m['file_url'])));

  @override
  Widget build(BuildContext context) {
    final teacher = Api.instance.isTeacher;
    final shown = _materials
        .where((m) => (_type.isEmpty || m['type'] == _type) && '${m['title']} ${m['description']}'.toLowerCase().contains(_search))
        .toList();
    final units = {for (final m in shown) textOr(m['unit_name'], 'Other')};
    return AppPage(
      title: 'Course Material',
      onRefresh: reload,
      fab: teacher
          ? AppFab(tooltip: 'Add material', onPressed: () => open<void>(MaterialFormScreen(schoolClass: widget.schoolClass)))
          : null,
      children: content(() => [
            SectionLabel(
              [textOr(widget.schoolClass['name']), textOr(asMap(widget.schoolClass['teacher'])['name'])].where((t) => t.isNotEmpty).join(' · '),
            ),
            if (_materials.isEmpty)
              EmptyNote(
                teacher ? 'Tap + to share a syllabus, reading, slides or video.' : 'Your teacher has not shared anything yet.',
                title: 'No material yet',
                icon: Icons.menu_book_outlined,
              )
            else ...[
              SearchField(hint: 'Search materials', onChanged: (v) => setState(() => _search = v.toLowerCase())),
              FilterPills(
                options: {
                  '': 'All',
                  for (final type in materialTypes.entries)
                    if (_materials.any((m) => m['type'] == type.key)) type.key: type.value,
                },
                value: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
              if (shown.isEmpty) const Note('Nothing matches.', center: true),
              for (final unit in units) ...[
                SectionLabel(unit),
                ListCard(
                  children: [
                    for (final m in shown.where((m) => textOr(m['unit_name'], 'Other') == unit))
                      RowTile(
                        leading: FileBadge(textOr(m['file_url'])),
                        title: textOr(m['title']),
                        subtitle: textOr(m['description'], materialTypes[m['type']] ?? ''),
                        trailing: Icon(
                          teacher ? Icons.more_vert : Icons.open_in_new,
                          size: 20,
                          color: context.colors.primaryText,
                        ),
                        onTap: busy ? null : () => teacher ? _menu(m) : _openFile(m),
                      ),
                  ],
                ),
              ],
            ],
          ]),
    );
  }
}

class MaterialFormScreen extends StatefulWidget {
  const MaterialFormScreen({required this.schoolClass, this.material, super.key});

  final Json schoolClass;
  final Json? material;

  @override
  State<MaterialFormScreen> createState() => _MaterialFormScreenState();
}

class _MaterialFormScreenState extends State<MaterialFormScreen> with Busy {
  late final _old = widget.material ?? const <String, dynamic>{};
  late final _oldUrl = textOr(_old['file_url']);
  late final _title = TextEditingController(text: textOr(_old['title']));
  late final _unit = TextEditingController(text: textOr(_old['unit_name']));
  late final _description = TextEditingController(text: textOr(_old['description']));
  late final _link = TextEditingController(text: _isUpload ? '' : _oldUrl);
  late String _type = textOr(_old['type'], 'reading');
  late String? _file = _isUpload ? _oldUrl : null;

  /// Files uploaded here are stored under /uploads/. Anything else is a link.
  bool get _isUpload => _oldUrl.contains('/uploads/');

  @override
  void dispose() {
    for (final c in [_title, _unit, _description, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final link = _link.text.trim();
    final url = _file ?? link;
    final problem = _title.text.trim().isEmpty
        ? 'Enter a title.'
        : url.isEmpty
            ? 'Upload a file or paste a link.'
            : _file == null && !isWebLink(link)
                ? 'The link must start with https://'
                : null;
    if (problem != null) return showMessage(context, problem);
    final body = {
      'title': _title.text.trim(),
      'unit_name': textOr(_unit.text, _type == 'syllabus' ? 'Syllabus' : 'General'),
      'description': _description.text.trim(),
      'type': _type,
      'file_url': url,
    };
    final path = '/classes/${widget.schoolClass['id']}/materials';
    if (await run(
          () => widget.material == null ? Api.instance.post(path, body) : Api.instance.patch('$path/${_old['id']}', body),
        ) &&
        mounted) {
      popWith(context, widget.material == null ? 'Material added.' : 'Material updated.');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.material == null ? 'Add Material' : 'Edit Material',
        bottom: AppButton('Save', busy: busy, onPressed: _save),
        children: [
          AppField(
            controller: _title,
            label: 'Title',
            hint: 'e.g. Chapter 8 Reading',
            capitals: TextCapitalization.sentences,
          ),
          PickerField(
            label: 'Type',
            value: materialTypes[_type],
            onTap: () async {
              final type = await choose(context, title: 'Type', options: materialTypes, selected: _type);
              if (type != null && mounted) setState(() => _type = type);
            },
          ),
          AppField(
            controller: _unit,
            label: 'Unit (optional)',
            hint: 'e.g. Unit 4: Photosynthesis',
            capitals: TextCapitalization.sentences,
          ),
          AppField(controller: _description, label: 'Description (optional)', capitals: TextCapitalization.sentences),
          const SectionLabel('File'),
          FileAttachment(url: _file, onChanged: (url) => setState(() => _file = url)),
          if (_file == null)
            AppField(
              controller: _link,
              label: 'Or paste a link',
              hint: 'https://…',
              keyboard: TextInputType.url,
              action: TextInputAction.done,
            ),
        ],
      );
}
