import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorSettingsAcademicYearScreen extends StatefulWidget {
  const DirectorSettingsAcademicYearScreen({super.key});

  @override
  State<DirectorSettingsAcademicYearScreen> createState() => _DirectorSettingsAcademicYearScreenState();
}

class _DirectorSettingsAcademicYearScreenState extends State<DirectorSettingsAcademicYearScreen> with ApiScreen {
  List<Map<String, dynamic>> _years = [];
  int? _yearId;

  @override
  Future<VoidCallback> fetch() async {
    final years = await ApiService.instance.getAcademicYears();
    return () {
      _years = years;
      if (!years.any((y) => asInt(y['id']) == _yearId)) {
        final current = years.where((y) => asBool(y['is_current'])).firstOrNull ?? years.firstOrNull;
        _yearId = asInt(current?['id']);
      }
    };
  }

  Map<String, dynamic>? get _year => _years.where((y) => asInt(y['id']) == _yearId).firstOrNull;

  Future<void> _change(Future<void> Function() action, String success) async {
    if (await submit(action, success: success) && mounted) await load(quiet: true);
  }

  Future<void> _addYear() async {
    final label = await showDialog<String>(context: context, builder: (_) => const _YearDialog());
    if (label == null) return;
    await _change(() async {
      final year = await ApiService.instance.createAcademicYear(label, isCurrent: _years.isEmpty);
      _yearId = asInt(year['id']);
    }, 'Academic year added.');
  }

  Future<void> _editTerm([Map<String, dynamic>? term]) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _TermDialog(term: term),
    );
    if (body == null) return;
    final api = ApiService.instance;
    if (term == null) {
      await _change(() => api.createTerm({...body, 'academic_year_id': _yearId}), 'Term added.');
    } else {
      await _change(() => api.updateTerm(asInt(term['id'])!, body), 'Term saved.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = ApiService.instance.isDirector;
    final year = _year;
    final isCurrent = asBool(year?['is_current']);
    return DirectorSettingsPage(
      section: 'Academic year',
      onSave: canEdit && !busy && year != null && !isCurrent
          ? () => _change(() => ApiService.instance.setCurrentAcademicYear(_yearId!), 'Current year changed.')
          : null,
      child: content(() {
        final terms = asMaps(year?['terms'])..sort((a, b) => '${a['starts_at']}'.compareTo('${b['starts_at']}'));
        return Column(
          children: [
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const DirectorHeading('Academic year'),
                      if (canEdit) DirectorButton.soft('Add year', dense: true, onPressed: busy ? null : _addYear),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorDropdown<int>(
                    label: 'Year',
                    hint: 'No academic year yet',
                    value: _yearId,
                    items: [
                      for (final y in _years)
                        (
                          value: asInt(y['id'])!,
                          label: '${textOr(y['label'])}${asBool(y['is_current']) ? ' (current)' : ''}',
                        ),
                    ],
                    onChanged: (v) => setState(() => _yearId = v),
                  ),
                  if (canEdit && year != null && !isCurrent) ...[
                    const SizedBox(height: 8),
                    const Text('Save changes to make this the current year.', style: kMutedStyle),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const DirectorHeading('Terms'),
                      if (canEdit)
                        DirectorButton.soft(
                          'Add term',
                          dense: true,
                          onPressed: busy || year == null ? null : () => _editTerm(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DirectorTable(
                    columns: const [
                      (label: 'Term', flex: 2),
                      (label: 'Starts', flex: 2),
                      (label: 'Ends', flex: 2),
                      (label: 'Status', flex: 2),
                    ],
                    emptyMessage: 'No terms in this year yet.',
                    rows: [
                      for (final t in terms)
                        DirectorTableRow(
                          onTap: canEdit && !busy ? () => _editTerm(t) : null,
                          [
                            Text(textOr(t['name']), style: kCellBoldStyle),
                            Text(dateText(t['starts_at']), style: kCellStyle),
                            Text(dateText(t['ends_at']), style: kCellStyle),
                            statusPillFor(t['status'] as String?),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _YearDialog extends StatefulWidget {
  const _YearDialog();

  @override
  State<_YearDialog> createState() => _YearDialogState();
}

class _YearDialogState extends State<_YearDialog> {
  final _label = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DirectorDialog(
        title: 'Add academic year',
        actions: [
          DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
          DirectorButton(
            'Add year',
            onPressed: () {
              final label = _label.text.trim();
              if (label.isNotEmpty) Navigator.of(context).pop(label);
            },
          ),
        ],
        child: DirectorTextField(label: 'Name', hint: 'e.g. 2027 to 2028', controller: _label),
      );
}

/// Returns the fields of a new term, or of [term] after editing.
class _TermDialog extends StatefulWidget {
  final Map<String, dynamic>? term;

  const _TermDialog({this.term});

  @override
  State<_TermDialog> createState() => _TermDialogState();
}

class _TermDialogState extends State<_TermDialog> {
  late final _name = TextEditingController(text: widget.term?['name'] as String?);
  late final _starts = TextEditingController(text: '${widget.term?['starts_at'] ?? ''}'.split('T').first);
  late final _ends = TextEditingController(text: '${widget.term?['ends_at'] ?? ''}'.split('T').first);
  late String _status = widget.term?['status'] as String? ?? 'upcoming';
  String? _problem;

  @override
  void dispose() {
    for (final c in [_name, _starts, _ends]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty || _starts.text.isEmpty || _ends.text.isEmpty) {
      setState(() => _problem = 'Enter a name and both dates.');
    } else if (_ends.text.compareTo(_starts.text) <= 0) {
      setState(() => _problem = 'The term must end after it starts.');
    } else {
      Navigator.of(context).pop({
        'name': _name.text.trim(),
        'starts_at': _starts.text,
        'ends_at': _ends.text,
        'status': _status,
      });
    }
  }

  @override
  Widget build(BuildContext context) => DirectorDialog(
        title: widget.term == null ? 'Add term' : 'Edit term',
        actions: [
          DirectorButton.soft('Cancel', onPressed: () => Navigator.of(context).pop()),
          DirectorButton(widget.term == null ? 'Add term' : 'Save term', onPressed: _save),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DirectorTextField(label: 'Name', hint: 'e.g. Term 1', controller: _name),
            const SizedBox(height: 14),
            DirectorCardRow(
              children: [
                DirectorDateField(label: 'Starts', controller: _starts),
                DirectorDateField(label: 'Ends', controller: _ends),
              ],
            ),
            const SizedBox(height: 14),
            DirectorDropdown<String>(
              label: 'Status',
              value: _status,
              items: [
                for (final s in ['upcoming', 'active', 'completed']) (value: s, label: humanizeStatus(s)),
              ],
              onChanged: (v) => setState(() => _status = v),
            ),
            if (_problem != null) ...[
              const SizedBox(height: 8),
              Text(_problem!, style: kMutedStyle.copyWith(color: DirectorColors.redText)),
            ],
          ],
        ),
      );
}
