import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/button.dart';
import '../../widgets/card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/layout.dart';
import '../../widgets/pill.dart';
import '../../widgets/table.dart';
import 'settings_api.dart';
import 'settings_page.dart';
import 'term_dialog.dart';

class AcademicYearScreen extends StatefulWidget {
  const AcademicYearScreen({super.key});

  @override
  State<AcademicYearScreen> createState() => _AcademicYearScreenState();
}

class _AcademicYearScreenState extends State<AcademicYearScreen> with ApiScreen {
  List<Map<String, dynamic>> _years = [];
  int? _yearId;

  Map<String, dynamic>? get _year => _years.where((y) => asInt(y['id']) == _yearId).firstOrNull;

  @override
  Future<VoidCallback> fetch() async {
    final years = await ApiService.instance.getAcademicYears();
    return () {
      _years = years;
      if (_year == null) {
        final current = years.where((y) => asBool(y['is_current'])).firstOrNull ?? years.firstOrNull;
        _yearId = asInt(current?['id']);
      }
    };
  }

  Future<void> _addYear() async {
    final label = await askForText(
      context,
      title: 'Add academic year',
      label: 'Name',
      hint: 'e.g. 2027 to 2028',
      action: 'Add year',
      multiline: false,
    );
    if (label == null) return;
    await submit(() async {
      final year = await ApiService.instance.createAcademicYear(label, isCurrent: _years.isEmpty);
      _yearId = asInt(year['id']);
    }, success: 'Academic year added.', reload: true);
  }

  Future<void> _editTerm([Map<String, dynamic>? term]) async {
    final body = await showTermDialog(context, term: term);
    if (body == null) return;
    final api = ApiService.instance;
    if (term == null) {
      await submit(
        () => api.createTerm({...body, 'academic_year_id': _yearId}),
        success: 'Term added.',
        reload: true,
      );
    } else {
      await submit(() => api.updateTerm(asInt(term['id'])!, body), success: 'Term saved.', reload: true);
    }
  }

  void _makeCurrent() => submit(
        () => ApiService.instance.setCurrentAcademicYear(_yearId!),
        success: 'Current year changed.',
        reload: true,
      );

  @override
  Widget build(BuildContext context) => SettingsPage(
        path: '/director/settings/academic-year',
        child: content(() => AppStack(children: [_yearCard(), _termsCard()])),
      );

  Widget _yearCard() {
    final canEdit = ApiService.instance.isDirector;
    return AppSection(
      title: 'Academic year',
      trailing: canEdit ? AppButton.soft('Add year', dense: true, onPressed: busy ? null : _addYear) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          AppDropdown<int>(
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
          if (canEdit && _year != null && !asBool(_year!['is_current']))
            AppButton('Make this the current year', busy: busy, onPressed: _makeCurrent),
        ],
      ),
    );
  }

  Widget _termsCard() {
    final canEdit = ApiService.instance.isDirector;
    final terms = asMaps(_year?['terms'])..sort((a, b) => '${a['starts_at']}'.compareTo('${b['starts_at']}'));
    return AppSection(
      title: 'Terms',
      trailing: canEdit
          ? AppButton.soft('Add term', dense: true, onPressed: busy || _year == null ? null : _editTerm)
          : null,
      child: AppTable(
        caption: 'Terms',
        columns: const [AppColumn('Term'), AppColumn('Starts'), AppColumn('Ends'), AppColumn('Status')],
        empty: 'No terms in this year yet.',
        rows: [
          for (final t in terms)
            AppRow(
              onTap: canEdit && !busy ? () => _editTerm(t) : null,
              [
                textOr(t['name']),
                dateText(t['starts_at']),
                dateText(t['ends_at']),
                StatusPill(t['status'] as String?),
              ],
            ),
        ],
      ),
    );
  }
}
